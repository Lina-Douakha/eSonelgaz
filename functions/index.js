const functions = require('firebase-functions');
const admin = require('firebase-admin');
const nodemailer = require('nodemailer');

admin.initializeApp();

const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: 'ml_douakha@esi.dz',
    pass: 'abcd efgh ijkl mnop',
  },
});

exports.sendOTPEmail = functions.https.onCall(async (data, _context) => {
  const { email, otp, name } = data;

  if (!email || !otp || !name) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Email, OTP et name sont requis'
    );
  }

  const mailOptions = {
    from: 'ml_douakha@esi.dz',
    to: email,
    subject: 'Votre code de vérification - Sonelgaz Réclamation',
    html: `
      <h2>Bienvenue chez Sonelgaz!</h2>
      <p>Bonjour ${name},</p>
      <p>Votre code de vérification est:</p>
      <h1 style="color: #FF9D00; text-align: center;">${otp}</h1>
      <p>Ce code expire dans 15 minutes.</p>
      <p>Ne partagez pas ce code avec d'autres personnes.</p>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    console.log('OTP email sent to:', email);
    return { success: true, message: 'Email envoyé avec succès' };
  } catch (error) {
    console.error('Erreur envoi OTP email:', error);
    throw new functions.https.HttpsError('internal', 'Erreur lors de l\'envoi de l\'email');
  }
});

exports.sendPasswordResetEmail = functions.https.onCall(async (data, _context) => {
  const { email, resetLink } = data;

  if (!email || !resetLink) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Email et resetLink sont requis'
    );
  }

  const mailOptions = {
    from: 'ml_douakha@esi.dz',
    to: email,
    subject: 'Réinitialisation de votre mot de passe - Sonelgaz',
    html: `
      <h2>Réinitialisation du mot de passe</h2>
      <p>Cliquez sur le lien pour réinitialiser votre mot de passe:</p>
      <a href="${resetLink}">Réinitialiser le mot de passe</a>
      <p>Si vous n'avez pas demandé cela, ignorez cet email.</p>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    console.log('Password reset email sent to:', email);
    return { success: true, message: 'Email envoyé avec succès' };
  } catch (error) {
    console.error('Erreur envoi reset email:', error);
    throw new functions.https.HttpsError('internal', 'Erreur lors de l\'envoi de l\'email');
  }
});

exports.logReclamationUpdate = functions.firestore
  .document('reclamations/{reclamationId}')
  .onUpdate(async (change, context) => {
    const newData = change.after.data();
    const oldData = change.before.data();
    const reclamationId = context.params.reclamationId;

    await admin.firestore().collection('auditLog').add({
      reclamationId: reclamationId,
      action: 'updated_reclamation',
      oldValue: oldData,
      newValue: newData,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      userId: newData.assignedTo || 'system',
    });

    console.log('Reclamation updated:', reclamationId);
    return null;
  });

// ============ NOTIFICATION PUSH AU CHANGEMENT DE STATUT ============
exports.notifierChangementStatut = functions.firestore
  .document('reclamations/{reclamationId}')
  .onUpdate(async (change, _context) => {
    const avant = change.before.data();
    const apres = change.after.data();

    // On ne fait rien si le statut n'a pas changé
    if (avant.status === apres.status) {
      console.log('Statut inchangé, aucune notification push');
      return null;
    }

    const nouveauStatut = apres.status;
    const userId = apres.userId;
    const reclamationId = apres.id; // ex: REC-ABC123

    if (!userId) {
      console.log('Pas de userId sur la réclamation');
      return null;
    }

    const db = admin.firestore();

    // 1. Récupérer le token FCM du client
    const userDoc = await db.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      console.log('Utilisateur introuvable: ' + userId);
      return null;
    }
    const fcmToken = userDoc.data().fcmToken;

    // 2. Créer la notification in-app (cohérence avec l'écran notifications)
    await db.collection('notifications').add({
      userId: userId,
      title: 'Mise à jour de votre réclamation',
      message:
        'Votre réclamation ' +
        reclamationId +
        ' est maintenant : ' +
        nouveauStatut,
      type: 'status_change',
      relatedReclamationId: reclamationId,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // 3. Envoyer le push FCM (si le client a un token)
    if (!fcmToken) {
      console.log('Pas de fcmToken pour le client, push non envoyé');
      return null;
    }

    const message = {
      token: fcmToken,
      notification: {
        title: 'Mise à jour de votre réclamation',
        body:
          'Votre réclamation ' +
          reclamationId +
          ' est maintenant : ' +
          nouveauStatut,
      },
      data: {
        type: 'status_change',
        reclamationId: reclamationId,
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'sonelgaz_canal_principal',
        },
      },
    };

    try {
      await admin.messaging().send(message);
      console.log('Push envoyé au client ' + userId);
    } catch (e) {
      console.log('Erreur envoi push: ' + e);
    }

    return null;
  });