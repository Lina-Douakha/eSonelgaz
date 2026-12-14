module.exports = {
  root: true,
  env: {
    node: true,
  },
  extends: [
    'eslint:recommended',
  ],
  parserOptions: {
    ecmaVersion: 2020,
  },
  rules: {
    'quotes': ['error', 'single'],
    'indent': ['error', 2],
    'no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
  },
};