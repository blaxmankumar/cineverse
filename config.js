// =====================================================
// CINEVERSE - Application Configuration
// =====================================================
// Update these values for your environment:
//   - Development: localhost / local MySQL
//   - Production:  RDS endpoint / strong passwords
// =====================================================

module.exports = {
  // Server
  PORT: 3000,

  // Database
  DB_HOST: 'YOUR_DB_SERVER_PRIVATE_IP_OR_RDS_ENDPOINT',
  DB_USER: 'appuser',
  DB_PASS: 'password123',
  DB_NAME: 'moviesdb',
  DB_POOL_LIMIT: 10,

  // Session
  SESSION_EXPIRY_DAYS: 7,
  BCRYPT_ROUNDS: 10,
};
