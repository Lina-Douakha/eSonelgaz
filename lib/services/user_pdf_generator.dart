import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

class UserPdfGenerator {
  static const PdfColor primaryColor = PdfColor.fromInt(0xFF003DA5);
  static const PdfColor secondaryColor = PdfColor.fromInt(0xFF00D47E);
  static const PdfColor accentColor = PdfColor.fromInt(0xFF4CAF50);
  static const PdfColor dangerColor = PdfColor.fromInt(0xFFE53E3E);
  static const PdfColor warningColor = PdfColor.fromInt(0xFFFF9800);
  static const PdfColor lightGray = PdfColor.fromInt(0xFFF5F5F5);
  static const PdfColor darkGray = PdfColor.fromInt(0xFF424242);

  static const Map<String, PdfColor> statusColors = {
    'Active': PdfColor.fromInt(0xFF00D47E),
    'Blocked': PdfColor.fromInt(0xFFFF9800),
    'Deleted': PdfColor.fromInt(0xFFE53E3E),
  };

  
  Future<String> generateUsersPdfFromList(List<AppUser> appUsers) async {
    try {
      final users = _convertAppUsersToMap(appUsers);
      final pdfData = await _generatePdf(users);
      final localPath = await _saveLocalPdf(pdfData);
      return localPath;
    } catch (e) {
      throw Exception('Erreur lors de la génération du PDF: $e');
    }
  }

  
  Future<String> generateDetailedUserPdf(
    AppUser user,
    List<Map<String, dynamic>> connectionRequests,
    List<Map<String, dynamic>> complaints,
  ) async {
    try {
      final pdf = pw.Document();
      final dateFormatter = DateFormat('dd/MM/yyyy HH,mm');
      final currentDate = DateTime.now();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(20),
          header: (context) => _buildDetailedHeader(dateFormatter, currentDate),
          footer: (context) => _buildFooter(context),
          build: (pw.Context context) {
            return [
              _buildUserInfoSection(
                user,
                connectionRequests.length,
                complaints.length,
              ),
              pw.SizedBox(height: 20),
              _buildStatusesSection(user),
              pw.SizedBox(height: 20),
              if (connectionRequests.isNotEmpty) ...[
                _buildConnectionRequestsSection(connectionRequests),
                pw.SizedBox(height: 20),
              ],
              if (complaints.isNotEmpty) ...[
                _buildComplaintsSection(complaints),
              ],
            ];
          },
        ),
      );

      final pdfData = pdf.save();
      final localPath = await _saveDetailedUserPdf(await pdfData, user.userId);
      return localPath;
    } catch (e) {
      throw Exception('Erreur lors de la génération du PDF détaillé: $e');
    }
  }

  List<Map<String, dynamic>> _convertAppUsersToMap(List<AppUser> appUsers) {
    return appUsers.map((user) {
      return {
        'id': user.userId,
        'name': user.name,
        'email': user.email,
        'role': user.role,
        'createdAt': user.createdAt,
        'isBlocked': user.isBlocked,
        'isDeleted': user.isDeleted,
        'status': user.isDeleted
            ? 'Deleted'
            : user.isBlocked
                ? 'Blocked'
                : 'Active',
        'phone': user.phone ?? '',
        'address': user.address ?? '',
      };
    }).toList();
  }

  Future<String> generateUsersPdf() async {
    try {
      final users = await _getUsersFromFirestore();
      final pdfData = await _generatePdf(users);
      final localPath = await _saveLocalPdf(pdfData);
      return localPath;
    } catch (e) {
      throw Exception('Erreur lors de la génération du PDF: $e');
    }
  }

  Future<List<Map<String, dynamic>>> _getUsersFromFirestore() async {
    try {
      final activeUsersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isBlocked', isEqualTo: false)
          .where('isDeleted', isEqualTo: false)
          .get();

      final blockedUsersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isBlocked', isEqualTo: true)
          .where('isDeleted', isEqualTo: false)
          .get();

      final deletedUsersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isDeleted', isEqualTo: true)
          .get();

      final allUsers = <Map<String, dynamic>>[];

      for (var doc in activeUsersSnapshot.docs) {
        final data = doc.data();
        allUsers.add({
          'id': doc.id,
          'name': data['name'] ?? 'Utilisateur Anonyme',
          'email': data['email'] ?? 'Email non fourni',
          'role': data['role'] ?? 'client',
          'createdAt': data['createdAt'],
          'isBlocked': false,
          'isDeleted': false,
          'status': 'Active',
          'phone': data['phone'] ?? '',
          'address': data['address'] ?? '',
        });
      }

      for (var doc in blockedUsersSnapshot.docs) {
        final data = doc.data();
        allUsers.add({
          'id': doc.id,
          'name': data['name'] ?? 'Utilisateur Anonyme',
          'email': data['email'] ?? 'Email non fourni',
          'role': data['role'] ?? 'client',
          'createdAt': data['createdAt'],
          'isBlocked': true,
          'isDeleted': false,
          'status': 'Blocked',
          'phone': data['phone'] ?? '',
          'address': data['address'] ?? '',
        });
      }

      for (var doc in deletedUsersSnapshot.docs) {
        final data = doc.data();
        allUsers.add({
          'id': doc.id,
          'name': data['name'] ?? 'Utilisateur Anonyme',
          'email': data['email'] ?? 'Email non fourni',
          'role': data['role'] ?? 'client',
          'createdAt': data['createdAt'],
          'isBlocked': false,
          'isDeleted': true,
          'status': 'Deleted',
          'phone': data['phone'] ?? '',
          'address': data['address'] ?? '',
        });
      }

      return allUsers;
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs: $e');
      throw Exception('Erreur lors de la récupération des données utilisateurs');
    }
  }

  Future<Uint8List> _generatePdf(List<Map<String, dynamic>> users) async {
    final pdf = pw.Document();
    final dateFormatter = DateFormat('dd/MM/yyyy HH,mm');
    final currentDate = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(20),
        header: (context) => _buildHeader(dateFormatter, currentDate),
        footer: (context) => _buildFooter(context),
        build: (pw.Context context) {
          return [
            _buildStatsSection(users),
            pw.SizedBox(height: 30),
            _buildUsersTable(users.take(15).toList()),
          ];
        },
      ),
    );

    if (users.length > 15) {
      final remainingUsers = users.skip(15).toList();
      final itemsPerPage = 25;

      for (int i = 0; i < remainingUsers.length; i += itemsPerPage) {
        final pageUsers = remainingUsers.skip(i).take(itemsPerPage).toList();

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.all(20),
            header: (context) => _buildContinuationHeader(),
            footer: (context) => _buildFooter(context),
            build: (pw.Context context) {
              return [
                _buildUsersTable(pageUsers),
              ];
            },
          ),
        );
      }
    }

    return pdf.save();
  }

  pw.Widget _buildDetailedHeader(DateFormat dateFormatter, DateTime currentDate) {
    return pw.Container(
      padding: pw.EdgeInsets.only(bottom: 20),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: primaryColor, width: 3),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'SONELGAZ',
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: primaryColor,
            ),
          ),
          pw.Text(
            'Rapport Détaillé Utilisateur',
            style: pw.TextStyle(
              fontSize: 16,
              color: darkGray,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Généré le',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: darkGray,
                ),
              ),
              pw.Text(
                dateFormatter.format(currentDate),
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildHeader(DateFormat dateFormatter, DateTime currentDate) {
    return pw.Container(
      padding: pw.EdgeInsets.only(bottom: 20),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: primaryColor, width: 3),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'SONELGAZ',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              pw.Text(
                'Rapport des Utilisateurs',
                style: pw.TextStyle(
                  fontSize: 16,
                  color: darkGray,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Généré le',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: darkGray,
                ),
              ),
              pw.Text(
                dateFormatter.format(currentDate),
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildContinuationHeader() {
    return pw.Container(
      padding: pw.EdgeInsets.only(bottom: 20),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: primaryColor, width: 2),
        ),
      ),
      child: pw.Text(
        'LISTE DES UTILISATEURS (Suite)',
        style: pw.TextStyle(
          fontSize: 18,
          fontWeight: pw.FontWeight.bold,
          color: primaryColor,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      padding: pw.EdgeInsets.only(top: 20),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: lightGray, width: 1),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Sonelgaz, Rapport automatique des utilisateurs',
            style: pw.TextStyle(
              fontSize: 10,
              color: darkGray,
            ),
          ),
          pw.Text(
            'Page ${context.pageNumber}',
            style: pw.TextStyle(
              fontSize: 10,
              color: darkGray,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildUserInfoSection(
    AppUser user,
    int connectionRequestCount,
    int complaintCount,
  ) {
    return pw.Container(
      padding: pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: lightGray,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: primaryColor, width: 1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'INFORMATIONS UTILISATEUR',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: primaryColor,
            ),
          ),
          pw.SizedBox(height: 12),
          _buildInfoLine('Nom', user.name.isEmpty ? 'Non fourni' : user.name),
          _buildInfoLine('Email', user.email.isEmpty ? 'Non fourni' : user.email),
          _buildInfoLine('Téléphone', user.phone?.isEmpty != false ? 'Non fourni' : user.phone!),
          _buildInfoLine('Adresse', user.address?.isEmpty != false ? 'Non fourni' : user.address!),
          _buildInfoLine('Rôle', user.role),
          _buildInfoLine('Méthode d\'inscription', user.signupMethod?.isEmpty != false ? 'Non fourni' : user.signupMethod!),
          _buildInfoLine('Créé le', _formatDate(user.createdAt)),
          _buildInfoLine('Dernière connexion', _formatDate(user.lastLogin)),
          pw.SizedBox(height: 12),
          pw.Divider(color: primaryColor),
          pw.SizedBox(height: 12),
          pw.Text(
            'ACTIVITÉS',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: primaryColor,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: [
              _buildActivityCard('Demandes de\nConnexion', connectionRequestCount.toString()),
              _buildActivityCard('Réclamations', complaintCount.toString()),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildActivityCard(String label, String count) {
    return pw.Container(
      padding: pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: warningColor, width: 1),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            count,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: warningColor,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9,
              color: darkGray,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildStatusesSection(AppUser user) {
    final statusText = user.isDeleted
        ? 'SUPPRIMÉ'
        : user.isBlocked
            ? 'BLOQUÉ'
            : 'ACTIF';
    final statusColor = user.isDeleted
        ? dangerColor
        : user.isBlocked
            ? warningColor
            : secondaryColor;

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
      children: [
        _buildStatusCard('Statut', statusText, statusColor),
        _buildStatusCard(
          'Email Vérifié',
          user.emailVerified ? 'OUI' : 'NON',
          user.emailVerified ? secondaryColor : warningColor,
        ),
        _buildStatusCard(
          'Compte Vérifié',
          user.isVerified ? 'OUI' : 'NON',
          user.isVerified ? secondaryColor : warningColor,
        ),
      ],
    );
  }

  pw.Widget _buildStatusCard(String label, String value, PdfColor color) {
    return pw.Container(
      padding: pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: color, width: 2),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10,
              color: darkGray,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildConnectionRequestsSection(
      List<Map<String, dynamic>> connectionRequests) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'DEMANDES DE CONNEXION (${connectionRequests.length})',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: primaryColor,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(
            color: lightGray,
            width: 1,
          ),
          columnWidths: {
            0: pw.FlexColumnWidth(2),
            1: pw.FlexColumnWidth(2),
            2: pw.FlexColumnWidth(1.5),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: primaryColor),
              children: [
                _buildTableHeader('Service', PdfColors.white),
                _buildTableHeader('Statut', PdfColors.white),
                _buildTableHeader('Date', PdfColors.white),
              ],
            ),
            ...connectionRequests.asMap().entries.map((entry) {
              final index = entry.key;
              final req = entry.value;
              final isEven = index % 2 == 0;

              return pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: isEven ? PdfColors.white : lightGray,
                ),
                children: [
                  _buildTableCell(req['serviceType'] ?? 'Inconnu'),
                  _buildTableCell(req['status'] ?? 'Attente'),
                  _buildTableCell(_formatDate(req['createdAt'])),
                ],
              );
            }).toList(),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildComplaintsSection(List<Map<String, dynamic>> complaints) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'RÉCLAMATIONS (${complaints.length})',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: dangerColor,
          ),
        ),
        pw.SizedBox(height: 12),
        ...complaints.asMap().entries.map((entry) {
          final complaint = entry.value;

          return pw.Container(
            margin: pw.EdgeInsets.only(bottom: 10),
            padding: pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFFFF5F5),
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: dangerColor, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  complaint['subject'] ?? 'Sans titre',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: darkGray,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  complaint['description'] ?? '',
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: darkGray,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Catégorie , ${complaint['category'] ?? 'Inconnu'}',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColor.fromInt(0xFF666666),
                      ),
                    ),
                    pw.Text(
                      _formatDate(complaint['createdAt']),
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColor.fromInt(0xFF666666),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Statut , ${complaint['status'] ?? 'Attente'}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromInt(0xFF666666),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  pw.Widget _buildStatsSection(List<Map<String, dynamic>> users) {
    final total = users.length;
    final active = users.where((u) => u['status'] == 'Active').length;
    final blocked = users.where((u) => u['status'] == 'Blocked').length;
    final deleted = users.where((u) => u['status'] == 'Deleted').length;

    return pw.Container(
      padding: pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: lightGray,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'STATISTIQUES GÉNÉRALES',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: primaryColor,
            ),
          ),
          pw.SizedBox(height: 15),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _buildStatCard('Total Utilisateurs', total.toString(), primaryColor),
              _buildStatCard('Actifs', active.toString(), secondaryColor),
              _buildStatCard('Bloqués', blocked.toString(), warningColor),
              _buildStatCard('Supprimés', deleted.toString(), dangerColor),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildStatCard(String title, String value, PdfColor color) {
    return pw.Container(
      padding: pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: color, width: 2),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              color: darkGray,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildUsersTable(List<Map<String, dynamic>> users) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'LISTE DES UTILISATEURS',
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: primaryColor,
          ),
        ),
        pw.SizedBox(height: 15),
        pw.Table(
          border: pw.TableBorder.all(
            color: lightGray,
            width: 1,
          ),
          columnWidths: {
            0: pw.FlexColumnWidth(2.5),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(2),
            3: pw.FlexColumnWidth(2),
            4: pw.FlexColumnWidth(1.5),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: primaryColor),
              children: [
                _buildTableHeader('Nom', PdfColors.white),
                _buildTableHeader('Email', PdfColors.white),
                _buildTableHeader('Rôle', PdfColors.white),
                _buildTableHeader('Date création', PdfColors.white),
                _buildTableHeader('Statut', PdfColors.white),
              ],
            ),
            ...users.asMap().entries.map((entry) {
              final index = entry.key;
              final user = entry.value;
              final isEven = index % 2 == 0;

              return pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: isEven ? PdfColors.white : lightGray,
                ),
                children: [
                  _buildTableCell(user['name'] ?? 'Nom non fourni'),
                  _buildTableCell(user['email'] ?? 'Email non fourni'),
                  _buildTableCell(user['role'] ?? 'client'),
                  _buildTableCell(_formatTimestamp(user['createdAt'])),
                  _buildStatusCell(user['status'] ?? 'Unknown'),
                ],
              );
            }).toList(),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text, [PdfColor? textColor]) {
    return pw.Container(
      padding: pw.EdgeInsets.all(12),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: pw.FontWeight.bold,
          fontSize: 12,
          color: textColor ?? darkGray,
        ),
      ),
    );
  }

  pw.Widget _buildTableCell(String text, [PdfColor? backgroundColor]) {
    return pw.Container(
      padding: pw.EdgeInsets.all(10),
      color: backgroundColor,
      child: pw.Text(
        text.length > 40 ? '${text.substring(0, 40)}...' : text,
        style: pw.TextStyle(
          fontSize: 10,
          color: backgroundColor != null ? PdfColors.white : darkGray,
        ),
      ),
    );
  }

  pw.Widget _buildStatusCell(String status) {
    return pw.Container(
      padding: pw.EdgeInsets.all(10),
      child: pw.Container(
        padding: pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: pw.BoxDecoration(
          color: statusColors[status] ?? darkGray,
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Text(
          status,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          textAlign: pw.TextAlign.center,
        ),
      ),
    );
  }

  pw.Widget _buildInfoLine(String label, String value) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 100,
            child: pw.Text(
              '$label , ',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10,
                color: darkGray,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Non défini';

    DateTime dateTime;
    if (timestamp is Timestamp) {
      dateTime = timestamp.toDate();
    } else if (timestamp is DateTime) {
      dateTime = timestamp;
    } else if (timestamp is String) {
      try {
        dateTime = DateTime.parse(timestamp);
      } catch (e) {
        return timestamp;
      }
    } else {
      return timestamp.toString();
    }

    return DateFormat('dd/MM/yyyy').format(dateTime);
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Non défini';

    DateTime dateTime;
    if (timestamp is Timestamp) {
      dateTime = timestamp.toDate();
    } else if (timestamp is DateTime) {
      dateTime = timestamp;
    } else if (timestamp is String) {
      try {
        dateTime = DateTime.parse(timestamp);
      } catch (e) {
        return timestamp;
      }
    } else {
      return timestamp.toString();
    }

    return DateFormat('dd/MM/yyyy HH,mm').format(dateTime);
  }

  Future<String> _saveLocalPdf(Uint8List pdfData) async {
    final directory = await getApplicationDocumentsDirectory();
    final dateFormatter = DateFormat('yyyy-MM-dd_HH-mm-ss');
    final fileName = 'rapport_utilisateurs_${dateFormatter.format(DateTime.now())}.pdf';
    final file = File('${directory.path}/$fileName');

    await file.writeAsBytes(pdfData);
    return file.path;
  }

  Future<String> _saveDetailedUserPdf(Uint8List pdfData, String userId) async {
    final directory = await getApplicationDocumentsDirectory();
    final dateFormatter = DateFormat('yyyy-MM-dd_HH-mm-ss');
    final fileName = 'rapport_utilisateur_${userId}_${dateFormatter.format(DateTime.now())}.pdf';
    final file = File('${directory.path}/$fileName');

    await file.writeAsBytes(pdfData);
    return file.path;
  }
}