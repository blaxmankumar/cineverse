// =====================================================
// CINEVERSE - Backend API Server
// Run on Server 2 (Application Server)
// =====================================================

const express = require('express');
const mysql = require('mysql2/promise');
const bcrypt = require('bcrypt');
const { v4: uuidv4 } = require('uuid');
const cookieParser = require('cookie-parser');
const path = require('path');

const config = require('./config');

const app = express();
const PORT = config.PORT;

const DB_CONFIG = {
  host: config.DB_HOST,
  user: config.DB_USER,
  password: config.DB_PASS,
  database: config.DB_NAME,
  waitForConnections: true,
  connectionLimit: config.DB_POOL_LIMIT,
  queueLimit: 0
};

// =====================================================
// MIDDLEWARE
// =====================================================
app.use(express.json());
app.use(cookieParser());
app.use(express.static(path.join(__dirname, 'public')));

// Database pool with auto-reconnect
let pool;

function createPool() {
  pool = mysql.createPool(DB_CONFIG);
  pool.on('error', (err) => {
    console.error('Database pool error:', err);
    if (err.code === 'PROTOCOL_CONNECTION_LOST' || err.code === 'ECONNREFUSED') {
      console.log('Reconnecting to database...');
      setTimeout(createPool, 2000);
    }
  });
  console.log('Database pool created');
}

createPool();

// Auth middleware
async function authenticate(req, res, next) {
  const sessionId = req.cookies?.session_id;
  if (!sessionId) return res.status(401).json({ error: 'Not authenticated' });

  try {
    const [sessions] = await pool.query(
      'SELECT s.*, u.id as user_id, u.username, u.display_name, u.email, u.avatar_url FROM sessions s JOIN users u ON s.user_id = u.id WHERE s.id = ? AND s.expires_at > NOW()',
      [sessionId]
    );
    if (sessions.length === 0) return res.status(401).json({ error: 'Session expired' });
    req.user = sessions[0];
    next();
  } catch (err) {
    res.status(500).json({ error: 'Auth error' });
  }
}

// Optional auth - doesn't fail, just sets req.user if available
async function optionalAuth(req, res, next) {
  const sessionId = req.cookies?.session_id;
  if (!sessionId) return next();
  try {
    const [sessions] = await pool.query(
      'SELECT s.*, u.id as user_id, u.username, u.display_name, u.email FROM sessions s JOIN users u ON s.user_id = u.id WHERE s.id = ? AND s.expires_at > NOW()',
      [sessionId]
    );
    if (sessions.length > 0) req.user = sessions[0];
  } catch (err) { /* ignore */ }
  next();
}

// =====================================================
// AUTH ENDPOINTS
// =====================================================

// Register
app.post('/api/auth/register', async (req, res) => {
  const { username, email, password, display_name } = req.body;
  if (!username || !email || !password) return res.status(400).json({ error: 'All fields required' });

  try {
    const passwordHash = await bcrypt.hash(password, config.BCRYPT_ROUNDS);
    const [result] = await pool.query(
      'INSERT INTO users (username, email, password_hash, display_name) VALUES (?, ?, ?, ?)',
      [username, email, passwordHash, display_name || username]
    );

    // Auto-login after register
    const sessionId = uuidv4();
    await pool.query(
      'INSERT INTO sessions (id, user_id, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 7 DAY))',
      [sessionId, result.insertId]
    );

    res.cookie('session_id', sessionId, { httpOnly: true, maxAge: 7 * 24 * 60 * 60 * 1000 });
    res.json({ success: true, user: { id: result.insertId, username, display_name: display_name || username, email } });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') return res.status(400).json({ error: 'Username or email already exists' });
    res.status(500).json({ error: 'Registration failed' });
  }
});

// Login
app.post('/api/auth/login', async (req, res) => {
  const { email, password } = req.body;
  if (!email || !password) return res.status(400).json({ error: 'Email and password required' });

  try {
    const [users] = await pool.query('SELECT * FROM users WHERE email = ?', [email]);
    if (users.length === 0) return res.status(401).json({ error: 'Invalid credentials' });

    const valid = await bcrypt.compare(password, users[0].password_hash);
    if (!valid) return res.status(401).json({ error: 'Invalid credentials' });

    const sessionId = uuidv4();
    await pool.query(
      'INSERT INTO sessions (id, user_id, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 7 DAY))',
      [sessionId, users[0].id]
    );

    res.cookie('session_id', sessionId, { httpOnly: true, maxAge: 7 * 24 * 60 * 60 * 1000 });
    res.json({
      success: true,
      user: { id: users[0].id, username: users[0].username, display_name: users[0].display_name, email: users[0].email }
    });
  } catch (err) {
    res.status(500).json({ error: 'Login failed' });
  }
});

// Logout
app.post('/api/auth/logout', async (req, res) => {
  const sessionId = req.cookies?.session_id;
  if (sessionId) {
    await pool.query('DELETE FROM sessions WHERE id = ?', [sessionId]).catch(() => {});
    res.clearCookie('session_id');
  }
  res.json({ success: true });
});

// Get current user
app.get('/api/auth/me', authenticate, (req, res) => {
  res.json({
    user: {
      id: req.user.user_id,
      username: req.user.username,
      display_name: req.user.display_name,
      email: req.user.email,
      avatar_url: req.user.avatar_url
    }
  });
});

// =====================================================
// MOVIES ENDPOINTS
// =====================================================

// Get all movies with filters
app.get('/api/movies', optionalAuth, async (req, res) => {
  try {
    const { genre, year, sort, search, page = 1, limit = 20 } = req.query;
    let query = 'SELECT * FROM movies WHERE 1=1';
    let params = [];

    if (genre && genre !== 'All') { query += ' AND genre = ?'; params.push(genre); }
    if (year) { query += ' AND release_year = ?'; params.push(year); }
    if (search) { query += ' AND (title LIKE ? OR director LIKE ? OR cast_members LIKE ?)'; params.push(`%${search}%`, `%${search}%`, `%${search}%`); }

    // Sorting
    switch (sort) {
      case 'rating_desc': query += ' ORDER BY rating DESC'; break;
      case 'rating_asc': query += ' ORDER BY rating ASC'; break;
      case 'year_desc': query += ' ORDER BY release_year DESC'; break;
      case 'year_asc': query += ' ORDER BY release_year ASC'; break;
      case 'title_asc': query += ' ORDER BY title ASC'; break;
      case 'title_desc': query += ' ORDER BY title DESC'; break;
      default: query += ' ORDER BY rating DESC';
    }

    const offset = (page - 1) * limit;
    query += ' LIMIT ? OFFSET ?';
    params.push(parseInt(limit), parseInt(offset));

    const [movies] = await pool.query(query, params);

    // Get total count
    let countQuery = 'SELECT COUNT(*) as total FROM movies WHERE 1=1';
    let countParams = [];
    if (genre && genre !== 'All') { countQuery += ' AND genre = ?'; countParams.push(genre); }
    if (year) { countQuery += ' AND release_year = ?'; countParams.push(year); }
    if (search) { countQuery += ' AND (title LIKE ? OR director LIKE ? OR cast_members LIKE ?)'; countParams.push(`%${search}%`, `%${search}%`, `%${search}%`); }

    const [countResult] = await pool.query(countQuery, countParams);

    // If user logged in, mark watchlisted movies
    if (req.user) {
      const [watchlist] = await pool.query('SELECT movie_id FROM watchlist WHERE user_id = ?', [req.user.user_id]);
      const watchlistIds = new Set(watchlist.map(w => w.movie_id));
      movies.forEach(m => m.in_watchlist = watchlistIds.has(m.id));
    }

    res.json({ movies, total: countResult[0].total, page: parseInt(page), limit: parseInt(limit) });
  } catch (err) {
    console.error('Movies fetch error:', err);
    res.status(500).json({ error: 'Failed to fetch movies' });
  }
});

// Get genres list
app.get('/api/genres', async (req, res) => {
  try {
    const [genres] = await pool.query('SELECT DISTINCT genre FROM movies ORDER BY genre');
    res.json(genres.map(g => g.genre));
  } catch (err) {
    res.status(500).json({ error: 'Failed to fetch genres' });
  }
});

// Get single movie with details
app.get('/api/movies/:id', optionalAuth, async (req, res) => {
  try {
    const [movies] = await pool.query('SELECT * FROM movies WHERE id = ?', [req.params.id]);
    if (movies.length === 0) return res.status(404).json({ error: 'Movie not found' });

    const movie = movies[0];

    // Get reviews with user info
    const [reviews] = await pool.query(
      `SELECT r.*, u.username, u.display_name, u.avatar_url 
       FROM reviews r JOIN users u ON r.user_id = u.id 
       WHERE r.movie_id = ? ORDER BY r.helpful_count DESC, r.created_at DESC`,
      [req.params.id]
    );

    // Check if in user's watchlist
    let inWatchlist = false;
    let userReview = null;
    if (req.user) {
      const [wl] = await pool.query('SELECT id FROM watchlist WHERE user_id = ? AND movie_id = ?', [req.user.user_id, req.params.id]);
      inWatchlist = wl.length > 0;
      userReview = reviews.find(r => r.user_id === req.user.user_id) || null;
    }

    // Get similar movies (same genre)
    const [similar] = await pool.query(
      'SELECT id, title, poster_url, rating, release_year FROM movies WHERE genre = ? AND id != ? ORDER BY rating DESC LIMIT 5',
      [movie.genre, movie.id]
    );

    res.json({ movie, reviews, similar, in_watchlist: inWatchlist, user_review: userReview });
  } catch (err) {
    console.error('Movie detail error:', err);
    res.status(500).json({ error: 'Failed to fetch movie' });
  }
});

// Add a movie
app.post('/api/movies', authenticate, async (req, res) => {
  const { title, genre, release_year, director, cast_members, description, duration_minutes, poster_url, trailer_url, language } = req.body;
  if (!title || !genre || !release_year || !director) return res.status(400).json({ error: 'Title, genre, year, and director are required' });

  try {
    const [result] = await pool.query(
      'INSERT INTO movies (title, genre, release_year, director, cast_members, description, duration_minutes, poster_url, trailer_url, language) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [title, genre, release_year, director, cast_members || '', description || '', duration_minutes || 120, poster_url || '', trailer_url || '', language || 'English']
    );
    const [movie] = await pool.query('SELECT * FROM movies WHERE id = ?', [result.insertId]);
    res.json({ success: true, movie: movie[0] });
  } catch (err) {
    res.status(500).json({ error: 'Failed to add movie' });
  }
});

// Delete a movie
app.delete('/api/movies/:id', authenticate, async (req, res) => {
  try {
    await pool.query('DELETE FROM movies WHERE id = ?', [req.params.id]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Failed to delete movie' });
  }
});

// =====================================================
// REVIEWS ENDPOINTS
// =====================================================

// Add/update review
app.post('/api/movies/:id/reviews', authenticate, async (req, res) => {
  const { rating, review_text } = req.body;
  if (!rating || rating < 0 || rating > 10) return res.status(400).json({ error: 'Rating must be 0-10' });

  try {
    await pool.query(
      `INSERT INTO reviews (user_id, movie_id, rating, review_text) VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE rating = VALUES(rating), review_text = VALUES(review_text)`,
      [req.user.user_id, req.params.id, rating, review_text || '']
    );

    // Recalculate movie average rating
    const [avg] = await pool.query(
      'SELECT AVG(rating) as avg_rating, COUNT(*) as vote_count FROM reviews WHERE movie_id = ?',
      [req.params.id]
    );
    await pool.query(
      'UPDATE movies SET rating = ?, vote_count = ? WHERE id = ?',
      [Math.round(avg[0].avg_rating * 10) / 10, avg[0].vote_count, req.params.id]
    );

    res.json({ success: true });
  } catch (err) {
    console.error('Review error:', err);
    res.status(500).json({ error: 'Failed to post review' });
  }
});

// Mark review helpful
app.post('/api/reviews/:id/helpful', async (req, res) => {
  try {
    await pool.query('UPDATE reviews SET helpful_count = helpful_count + 1 WHERE id = ?', [req.params.id]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Failed to update' });
  }
});

// =====================================================
// WATCHLIST ENDPOINTS
// =====================================================

// Get user watchlist
app.get('/api/watchlist', authenticate, async (req, res) => {
  try {
    const [movies] = await pool.query(
      `SELECT m.*, w.added_at FROM watchlist w 
       JOIN movies m ON w.movie_id = m.id 
       WHERE w.user_id = ? ORDER BY w.added_at DESC`,
      [req.user.user_id]
    );
    res.json(movies);
  } catch (err) {
    res.status(500).json({ error: 'Failed to fetch watchlist' });
  }
});

// Add to watchlist
app.post('/api/watchlist/:movieId', authenticate, async (req, res) => {
  try {
    await pool.query('INSERT IGNORE INTO watchlist (user_id, movie_id) VALUES (?, ?)', [req.user.user_id, req.params.movieId]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Failed to add to watchlist' });
  }
});

// Remove from watchlist
app.delete('/api/watchlist/:movieId', authenticate, async (req, res) => {
  try {
    await pool.query('DELETE FROM watchlist WHERE user_id = ? AND movie_id = ?', [req.user.user_id, req.params.movieId]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Failed to remove from watchlist' });
  }
});

// =====================================================
// STATS ENDPOINT
// =====================================================
app.get('/api/stats', async (req, res) => {
  try {
    const [movieCount] = await pool.query('SELECT COUNT(*) as count FROM movies');
    const [userCount] = await pool.query('SELECT COUNT(*) as count FROM users');
    const [reviewCount] = await pool.query('SELECT COUNT(*) as count FROM reviews');
    const [topRated] = await pool.query('SELECT title, rating FROM movies ORDER BY rating DESC LIMIT 1');
    res.json({
      total_movies: movieCount[0].count,
      total_users: userCount[0].count,
      total_reviews: reviewCount[0].count,
      top_rated: topRated[0] || null
    });
  } catch (err) {
    res.status(500).json({ error: 'Failed to fetch stats' });
  }
});

// =====================================================
// HEALTH CHECK
// =====================================================
app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'healthy', database: 'connected', uptime: process.uptime() });
  } catch (err) {
    res.status(500).json({ status: 'unhealthy', database: 'disconnected' });
  }
});

// =====================================================
// SERVE FRONTEND
// =====================================================
app.get('*', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

// =====================================================
// START SERVER
// =====================================================
app.listen(PORT, '0.0.0.0', () => {
  console.log(`
  ╔═══════════════════════════════════════════╗
  ║                                           ║
  ║   🎬  CineVerse API Server Running        ║
  ║                                           ║
  ║   Port: ${PORT}                             ║
  ║   URL:  http://0.0.0.0:${PORT}              ║
  ║                                           ║
  ╚═══════════════════════════════════════════╝
  `);
});
