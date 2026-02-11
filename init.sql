-- =====================================================
-- CINEVERSE - MOVIES DATABASE
-- Production-Grade Schema
-- Run this on Server 1 (Database Server)
-- =====================================================

CREATE DATABASE IF NOT EXISTS moviesdb;
USE moviesdb;

-- =====================================================
-- USERS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    display_name VARCHAR(100),
    avatar_url VARCHAR(500) DEFAULT NULL,
    bio TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- =====================================================
-- MOVIES TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS movies (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    genre VARCHAR(100) NOT NULL,
    release_year INT NOT NULL,
    director VARCHAR(255) NOT NULL,
    cast_members TEXT,
    rating DECIMAL(3,1) DEFAULT 0.0,
    vote_count INT DEFAULT 0,
    duration_minutes INT DEFAULT 120,
    description TEXT,
    poster_url VARCHAR(500),
    backdrop_url VARCHAR(500),
    trailer_url VARCHAR(500),
    language VARCHAR(50) DEFAULT 'English',
    budget_millions DECIMAL(10,1) DEFAULT NULL,
    box_office_millions DECIMAL(10,1) DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- =====================================================
-- REVIEWS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS reviews (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    movie_id INT NOT NULL,
    rating DECIMAL(3,1) NOT NULL CHECK (rating >= 0 AND rating <= 10),
    review_text TEXT,
    helpful_count INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (movie_id) REFERENCES movies(id) ON DELETE CASCADE,
    UNIQUE KEY unique_user_movie (user_id, movie_id)
);

-- =====================================================
-- WATCHLIST TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS watchlist (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    movie_id INT NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (movie_id) REFERENCES movies(id) ON DELETE CASCADE,
    UNIQUE KEY unique_watchlist (user_id, movie_id)
);

-- =====================================================
-- SESSIONS TABLE (for auth)
-- =====================================================
CREATE TABLE IF NOT EXISTS sessions (
    id VARCHAR(128) PRIMARY KEY,
    user_id INT NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- =====================================================
-- CREATE APP USER (for remote connection)
-- =====================================================
CREATE USER IF NOT EXISTS 'appuser'@'%' IDENTIFIED BY 'password123';
GRANT ALL PRIVILEGES ON moviesdb.* TO 'appuser'@'%';
FLUSH PRIVILEGES;

-- =====================================================
-- SAMPLE USERS (passwords are bcrypt hash of 'password123')
-- =====================================================
INSERT INTO users (username, email, password_hash, display_name, bio) VALUES
('cinephile_max', 'max@example.com', '$2b$10$tbtOXAqmcvcMpGnh7DfjCej8PFsMR.BJot1LIuqxFYiPG0CiYFrUO', 'Max Turner', 'Film critic & eternal movie enthusiast. Nolan fanboy.'),
('movie_queen', 'sarah@example.com', '$2b$10$tbtOXAqmcvcMpGnh7DfjCej8PFsMR.BJot1LIuqxFYiPG0CiYFrUO', 'Sarah Chen', 'I watch 300+ movies a year. Horror is life.'),
('director_fan', 'raj@example.com', '$2b$10$tbtOXAqmcvcMpGnh7DfjCej8PFsMR.BJot1LIuqxFYiPG0CiYFrUO', 'Raj Patel', 'Bollywood meets Hollywood. Love world cinema.'),
('scifi_nerd', 'alex@example.com', '$2b$10$tbtOXAqmcvcMpGnh7DfjCej8PFsMR.BJot1LIuqxFYiPG0CiYFrUO', 'Alex Rivera', 'Sci-Fi addict. If it has space, I am there.'),
('classic_lover', 'emma@example.com', '$2b$10$tbtOXAqmcvcMpGnh7DfjCej8PFsMR.BJot1LIuqxFYiPG0CiYFrUO', 'Emma Wilson', 'Old Hollywood forever. Golden age films are unmatched.');

-- =====================================================
-- SAMPLE MOVIES (30 movies with real data)
-- =====================================================
INSERT INTO movies (title, genre, release_year, director, cast_members, rating, vote_count, duration_minutes, description, poster_url, backdrop_url, trailer_url, language, budget_millions, box_office_millions) VALUES

-- Drama
('The Shawshank Redemption', 'Drama', 1994, 'Frank Darabont', 'Tim Robbins, Morgan Freeman, Bob Gunton', 9.3, 2700000, 142, 'A banker convicted of uxoricide forms a friendship over a quarter century with a hardened convict, while maintaining his innocence and trying to remain hopeful through simple compassion.', 'https://image.tmdb.org/t/p/w500/9cjIGRQL7tknfEMaWsJGNPNj5hS.jpg', 'https://image.tmdb.org/t/p/original/kXfqcdQKsToO0OUXHcrrNCHDBzO.jpg', 'https://www.youtube.com/embed/PLl99DlL6b4', 'English', 25.0, 58.3),

('The Green Mile', 'Drama', 1999, 'Frank Darabont', 'Tom Hanks, Michael Clarke Duncan, David Morse', 8.6, 1300000, 189, 'The lives of guards on Death Row are affected by one of their charges: a black man accused of child murder and rape, yet who has a mysterious gift.', 'https://image.tmdb.org/t/p/w500/o0lO84GI7qrG6XkLB8M4vPpmBnk.jpg', 'https://image.tmdb.org/t/p/original/l6hQWH9eDksNJNiXWYRkWqikOdu.jpg', 'https://www.youtube.com/embed/Ki4haFrqSrw', 'English', 60.0, 286.8),

('Forrest Gump', 'Drama', 1994, 'Robert Zemeckis', 'Tom Hanks, Robin Wright, Gary Sinise', 8.8, 2100000, 142, 'The history of the United States from the 1950s to the 70s unfolds from the perspective of an Alabama man with an IQ of 75, who yearns to be reunited with his childhood sweetheart.', 'https://image.tmdb.org/t/p/w500/arw2vcBveWOVZr6pxd9XTd1TdQa.jpg', 'https://image.tmdb.org/t/p/original/7c9UVPPiTPltouxRVY6N9uugaVA.jpg', 'https://www.youtube.com/embed/bLvqoHBptjg', 'English', 55.0, 678.2),

('Schindler''s List', 'Drama', 1993, 'Steven Spielberg', 'Liam Neeson, Ralph Fiennes, Ben Kingsley', 9.0, 1400000, 195, 'In German-occupied Poland during World War II, industrialist Oskar Schindler gradually becomes concerned for his Jewish workforce after witnessing their persecution by the Nazis.', 'https://image.tmdb.org/t/p/w500/sF1U4EUQS8YHUYjNl3pMGNIQyr0.jpg', 'https://image.tmdb.org/t/p/original/loRmRzQXZC0gBRuBxkZjq2cCnoj.jpg', 'https://www.youtube.com/embed/gG22XNhtnoY', 'English', 22.0, 322.2),

('Fight Club', 'Drama', 1999, 'David Fincher', 'Brad Pitt, Edward Norton, Helena Bonham Carter', 8.8, 2200000, 139, 'An insomniac office worker and a devil-may-care soap maker form an underground fight club that evolves into much more.', 'https://image.tmdb.org/t/p/w500/pB8BM7pdSp6B6Ih7QZ4DrQ3PmJK.jpg', 'https://image.tmdb.org/t/p/original/hZkgoQYus5dXo3H8T7Uef6DNknx.jpg', 'https://www.youtube.com/embed/qtRKdVHc-cE', 'English', 63.0, 101.2),

-- Sci-Fi
('Interstellar', 'Sci-Fi', 2014, 'Christopher Nolan', 'Matthew McConaughey, Anne Hathaway, Jessica Chastain', 8.7, 1900000, 169, 'When Earth becomes uninhabitable in the future, a farmer and ex-NASA pilot is tasked to pilot a spacecraft, along with a team of researchers, to find a new planet for humans.', 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg', 'https://image.tmdb.org/t/p/original/xJHokMbljvjADYdit5fK1DVfjko.jpg', 'https://www.youtube.com/embed/zSWdZVtXT7E', 'English', 165.0, 701.8),

('Inception', 'Sci-Fi', 2010, 'Christopher Nolan', 'Leonardo DiCaprio, Joseph Gordon-Levitt, Elliot Page', 8.8, 2400000, 148, 'A thief who steals corporate secrets through the use of dream-sharing technology is given the inverse task of planting an idea into the mind of a CEO.', 'https://image.tmdb.org/t/p/w500/oYuLEt3zVCKq57qu2F8dT7NIa6f.jpg', 'https://image.tmdb.org/t/p/original/8ZTVqvKDQ8emSGUEMjsS4yHAwrp.jpg', 'https://www.youtube.com/embed/YoHD9XEInc0', 'English', 160.0, 836.8),

('The Matrix', 'Sci-Fi', 1999, 'Lana Wachowski, Lilly Wachowski', 'Keanu Reeves, Laurence Fishburne, Carrie-Anne Moss', 8.7, 1900000, 136, 'When a beautiful stranger leads computer hacker Neo to a forbidding underworld, he discovers the shocking truth -- the life he knows is the elaborate deception of an evil cyber-intelligence.', 'https://image.tmdb.org/t/p/w500/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg', 'https://image.tmdb.org/t/p/original/fNG7i7RqMErkcqhohV2a6cV1Ehy.jpg', 'https://www.youtube.com/embed/vKQi3bBA1y8', 'English', 63.0, 466.4),

('Blade Runner 2049', 'Sci-Fi', 2017, 'Denis Villeneuve', 'Ryan Gosling, Harrison Ford, Ana de Armas', 8.0, 600000, 164, 'Young blade runner K discovers a long-buried secret that has the potential to plunge what is left of society into chaos, leading him on a quest to find a former blade runner who has been missing for 30 years.', 'https://image.tmdb.org/t/p/w500/gajva2L0rPYkEWjzgFlBXCAVBE5.jpg', 'https://image.tmdb.org/t/p/original/sAtoMqDVhNDQBc3QJL3RF6hlhGq.jpg', 'https://www.youtube.com/embed/gCcx85zbxz4', 'English', 150.0, 259.2),

('Dune', 'Sci-Fi', 2021, 'Denis Villeneuve', 'Timothee Chalamet, Rebecca Ferguson, Oscar Isaac', 8.0, 800000, 155, 'A noble family becomes embroiled in a war for control over the galaxy''s most valuable asset while its heir becomes troubled by visions of a dark future.', 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg', 'https://image.tmdb.org/t/p/original/jYEW5xZkZk2WTrdbMGAPFuBqbDc.jpg', 'https://www.youtube.com/embed/n9xhJrPXop4', 'English', 165.0, 402.0),

-- Action
('The Dark Knight', 'Action', 2008, 'Christopher Nolan', 'Christian Bale, Heath Ledger, Aaron Eckhart', 9.0, 2700000, 152, 'When the menace known as the Joker wreaks havoc and chaos on the people of Gotham, Batman must accept one of the greatest psychological and physical tests of his ability to fight injustice.', 'https://image.tmdb.org/t/p/w500/qJ2tW6WMUDux911BTUgMe1nUQAI.jpg', 'https://image.tmdb.org/t/p/original/nMKdUUepR0i5zn0y1T4CsSB5ez.jpg', 'https://www.youtube.com/embed/EXeTwQWrcwY', 'English', 185.0, 1006.0),

('Mad Max: Fury Road', 'Action', 2015, 'George Miller', 'Tom Hardy, Charlize Theron, Nicholas Hoult', 8.1, 1100000, 120, 'In a post-apocalyptic wasteland, a woman rebels against a tyrannical ruler in search for her homeland with the aid of a group of female prisoners, a psychotic worshiper and a drifter named Max.', 'https://image.tmdb.org/t/p/w500/8tZYtuWezp8JbcsvHYO0O46tFbo.jpg', 'https://image.tmdb.org/t/p/original/phszHPFVhPHhMZgo0fWTKBDQsJA.jpg', 'https://www.youtube.com/embed/hEJnMQG9ev8', 'English', 150.0, 380.4),

('John Wick', 'Action', 2014, 'Chad Stahelski', 'Keanu Reeves, Michael Nyqvist, Alfie Allen', 7.4, 700000, 101, 'An ex-hitman comes out of retirement to track down the gangsters that killed his dog and took everything from him.', 'https://image.tmdb.org/t/p/w500/fZPSd91yGE9fCcCe6OoQr6E3Bev.jpg', 'https://image.tmdb.org/t/p/original/umC04Cozevu8nn3JTDJ1pc7PVTn.jpg', 'https://www.youtube.com/embed/C0BMx-qxsP4', 'English', 20.0, 86.0),

('Gladiator', 'Action', 2000, 'Ridley Scott', 'Russell Crowe, Joaquin Phoenix, Connie Nielsen', 8.5, 1500000, 155, 'A former Roman General sets out to exact vengeance against the corrupt emperor who murdered his family and sent him into slavery.', 'https://image.tmdb.org/t/p/w500/ty8TGRuvJLPUmAR1H1nRIsgCLin.jpg', 'https://image.tmdb.org/t/p/original/bPcoar5L0yPjR5lBCqR5mEtrnhR.jpg', 'https://www.youtube.com/embed/owK1qxDselE', 'English', 103.0, 460.5),

('Top Gun: Maverick', 'Action', 2022, 'Joseph Kosinski', 'Tom Cruise, Miles Teller, Jennifer Connelly', 8.2, 500000, 130, 'After thirty years, Maverick is still pushing the envelope as a top naval aviator, but must confront ghosts of his past when he leads TOP GUN''s elite graduates on a mission that demands the ultimate sacrifice.', 'https://image.tmdb.org/t/p/w500/62HCnUTziyWcpDaBO2i1DG3wmnj.jpg', 'https://image.tmdb.org/t/p/original/AaV1YIdWKhAIBEJy2eYBajW0Ung.jpg', 'https://www.youtube.com/embed/giXco2jaZ_4', 'English', 170.0, 1493.2),

-- Thriller
('Parasite', 'Thriller', 2019, 'Bong Joon-ho', 'Song Kang-ho, Lee Sun-kyun, Cho Yeo-jeong', 8.5, 900000, 132, 'Greed and class discrimination threaten the newly formed symbiotic relationship between the wealthy Park family and the destitute Kim clan.', 'https://image.tmdb.org/t/p/w500/7IiTTgloJzvGI1TAYymCfbfl3vT.jpg', 'https://image.tmdb.org/t/p/original/TU9HIoVBPMfObwjJkMdcnAjcEhe.jpg', 'https://www.youtube.com/embed/5xH0HfJHsaY', 'Korean', 11.4, 263.0),

('Se7en', 'Thriller', 1995, 'David Fincher', 'Brad Pitt, Morgan Freeman, Gwyneth Paltrow', 8.6, 1700000, 127, 'Two detectives, a rookie and a veteran, hunt a serial killer who uses the seven deadly sins as his motives.', 'https://image.tmdb.org/t/p/w500/6yoghtyTpznpBik8PerXUFb7SnC.jpg', 'https://image.tmdb.org/t/p/original/sOpfEbJEKaKlSbwnmg3OIGX93fN.jpg', 'https://www.youtube.com/embed/znmZoVkCjpI', 'English', 33.0, 327.3),

('The Silence of the Lambs', 'Thriller', 1991, 'Jonathan Demme', 'Jodie Foster, Anthony Hopkins, Ted Levine', 8.6, 1500000, 118, 'A young FBI cadet must receive the help of an incarcerated and manipulative cannibal killer to help catch another serial killer.', 'https://image.tmdb.org/t/p/w500/uS9m8OBk1RVfUPbLYiTJpdOs38z.jpg', 'https://image.tmdb.org/t/p/original/mfwq2nMBzArzQ7Y9RKE8SKeeTkg.jpg', 'https://www.youtube.com/embed/W6GDil0rGls', 'English', 19.0, 272.7),

('Gone Girl', 'Thriller', 2014, 'David Fincher', 'Ben Affleck, Rosamund Pike, Neil Patrick Harris', 8.1, 1000000, 149, 'With his wife''s disappearance having become the focus of an intense media circus, a man sees the spotlight turned on him when it''s suspected that he may not be innocent.', 'https://image.tmdb.org/t/p/w500/lv5xShBIDPe7m7J1OdpTCnHNjjt.jpg', 'https://image.tmdb.org/t/p/original/55h8MqFJOSH8WF2cGnJIWb1xyXY.jpg', 'https://www.youtube.com/embed/2-_-1nJf8Vg', 'English', 61.0, 369.3),

-- Comedy
('The Grand Budapest Hotel', 'Comedy', 2014, 'Wes Anderson', 'Ralph Fiennes, F. Murray Abraham, Tony Revolori', 8.1, 900000, 99, 'A writer encounters the owner of an aging high-class hotel, who tells him of his early years serving as a lobby boy in the hotel''s glorious years under an exceptional concierge.', 'https://image.tmdb.org/t/p/w500/eWdyYQreja6JGCzqHWXpWHDrrPo.jpg', 'https://image.tmdb.org/t/p/original/nX5XotM9yprCKarRH4fzOq1VM1J.jpg', 'https://www.youtube.com/embed/1Fg5iWmQjwk', 'English', 25.0, 174.6),

('Superbad', 'Comedy', 2007, 'Greg Mottola', 'Jonah Hill, Michael Cera, Christopher Mintz-Plasse', 7.6, 600000, 113, 'Two co-dependent high school seniors are forced to deal with separation anxiety after their plan to stage a booze-soaked party goes awry.', 'https://image.tmdb.org/t/p/w500/ek8e8txUyUwd2BNqj6lFEerJfbq.jpg', 'https://image.tmdb.org/t/p/original/zrPpUlehQaBf8YjhLnJmFQM4TgT.jpg', 'https://www.youtube.com/embed/4eaZ_48ZYog', 'English', 20.0, 170.8),

-- Horror
('Get Out', 'Horror', 2017, 'Jordan Peele', 'Daniel Kaluuya, Allison Williams, Bradley Whitford', 7.7, 700000, 104, 'A young African-American visits his white girlfriend''s parents for the weekend, where his simmering uneasiness about their reception of him eventually reaches a boiling point.', 'https://image.tmdb.org/t/p/w500/qbaIBj1cOEzRTx0T77UMeEuFYal.jpg', 'https://image.tmdb.org/t/p/original/wSqUXMcHT1zV1U9OeCzSJSmoYtB.jpg', 'https://www.youtube.com/embed/DzfpyUB60YY', 'English', 4.5, 255.5),

('The Conjuring', 'Horror', 2013, 'James Wan', 'Vera Farmiga, Patrick Wilson, Lili Taylor', 7.5, 600000, 112, 'Paranormal investigators Ed and Lorraine Warren work to help a family terrorized by a dark presence in their farmhouse.', 'https://image.tmdb.org/t/p/w500/wVYREutTvI2tmxr6ujrHT704wGF.jpg', 'https://image.tmdb.org/t/p/original/ng3L7Aq6LJCq0eFOiHZPmI4Xyel.jpg', 'https://www.youtube.com/embed/k10ETZ41q5o', 'English', 20.0, 319.5),

('Hereditary', 'Horror', 2018, 'Ari Aster', 'Toni Collette, Milly Shapiro, Gabriel Byrne', 7.3, 400000, 127, 'A grieving family is haunted by tragic and disturbing occurrences after the death of their secretive grandmother.', 'https://image.tmdb.org/t/p/w500/p9fmuz2Ix3TIgMELpLNhafRqFeG.jpg', 'https://image.tmdb.org/t/p/original/2MGMUD3B8cfiFasiy4QTFE8r9KP.jpg', 'https://www.youtube.com/embed/V6wWKNij_1M', 'English', 10.0, 80.0),

-- Animation
('Spider-Man: Into the Spider-Verse', 'Animation', 2018, 'Bob Persichetti, Peter Ramsey', 'Shameik Moore, Jake Johnson, Hailee Steinfeld', 8.4, 500000, 117, 'Teen Miles Morales becomes the Spider-Man of his reality, crossing his path with five counterparts from other dimensions to stop a threat for all realities.', 'https://image.tmdb.org/t/p/w500/iiZZdoQBEYBv6id8su7ImL0oCbD.jpg', 'https://image.tmdb.org/t/p/original/6qVF3bYV4OOsMCBi4TCyR0LhYoq.jpg', 'https://www.youtube.com/embed/g4Hbz2jLxvQ', 'English', 90.0, 384.3),

('Spirited Away', 'Animation', 2001, 'Hayao Miyazaki', 'Rumi Hiiragi, Miyu Irino, Mari Natsuki', 8.6, 800000, 125, 'During her family''s move to the suburbs, a sullen 10-year-old girl wanders into a world ruled by gods, witches and spirits, where humans are changed into beasts.', 'https://image.tmdb.org/t/p/w500/39wmItIWsg5sZMyRUHLkWBcuVCM.jpg', 'https://image.tmdb.org/t/p/original/bSXfU4dwZyBA1vMmXvejdRXBvuF.jpg', 'https://www.youtube.com/embed/ByXuk9QqQkk', 'Japanese', 19.0, 395.6),

-- Crime
('Pulp Fiction', 'Crime', 1994, 'Quentin Tarantino', 'John Travolta, Uma Thurman, Samuel L. Jackson', 8.9, 2100000, 154, 'The lives of two mob hitmen, a boxer, a gangster and his wife, and a pair of diner bandits intertwine in four tales of violence and redemption.', 'https://image.tmdb.org/t/p/w500/d5iIlFn5s0ImszYzBPb8JPIfbXD.jpg', 'https://image.tmdb.org/t/p/original/suaEOtk1N1sgg2QM528GlEHBXkx.jpg', 'https://www.youtube.com/embed/s7EdQ4FqbhY', 'English', 8.0, 213.9),

('The Departed', 'Crime', 2006, 'Martin Scorsese', 'Leonardo DiCaprio, Matt Damon, Jack Nicholson', 8.5, 1300000, 151, 'An undercover cop and a mole in the police attempt to identify each other while infiltrating an Irish gang in South Boston.', 'https://image.tmdb.org/t/p/w500/nT97ifVT2J1yMQmeq20Dqv60Ms.jpg', 'https://image.tmdb.org/t/p/original/2W4ZvACqMKgGpMFPdnEaEHOdqyv.jpg', 'https://www.youtube.com/embed/iQpb1LoeVUc', 'English', 90.0, 291.5),

-- Romance
('La La Land', 'Romance', 2016, 'Damien Chazelle', 'Ryan Gosling, Emma Stone, John Legend', 8.0, 600000, 128, 'While navigating their careers in Los Angeles, a pianist and an actress fall in love while attempting to reconcile their aspirations for the future.', 'https://image.tmdb.org/t/p/w500/uDO8zWDhfWwoFdKS4fzkUJt0Rf0.jpg', 'https://image.tmdb.org/t/p/original/jOFZlVjeNPCqfMt1rFIGLfSxNSH.jpg', 'https://www.youtube.com/embed/0pdqf4P9MB8', 'English', 30.0, 447.0),

('Eternal Sunshine of the Spotless Mind', 'Romance', 2004, 'Michel Gondry', 'Jim Carrey, Kate Winslet, Kirsten Dunst', 8.3, 1000000, 108, 'When their relationship turns sour, a couple undergoes a medical procedure to have each other erased from their memories forever.', 'https://image.tmdb.org/t/p/w500/5MwkWH9tYHv3mV9OdYTMR5qreIz.jpg', 'https://image.tmdb.org/t/p/original/7y3IbHKkwxECdNjFxJnDzXq0tH5.jpg', 'https://www.youtube.com/embed/07-QBnEkgXU', 'English', 20.0, 72.3);

-- =====================================================
-- SAMPLE REVIEWS
-- =====================================================
INSERT INTO reviews (user_id, movie_id, rating, review_text, helpful_count) VALUES
(1, 1, 10.0, 'A masterpiece that defines cinema. The storytelling, acting, and hope embedded in every frame make this the greatest film ever made. Morgan Freeman''s narration is iconic.', 342),
(2, 1, 9.5, 'Watched this for the 20th time and it still hits different. The ending gives me chills every single time.', 187),
(3, 1, 9.0, 'Tim Robbins and Morgan Freeman deliver performances of a lifetime. A must-watch for everyone.', 95),
(1, 6, 9.5, 'Nolan outdid himself. The science is real, the emotions are raw, and Hans Zimmer''s score is otherworldly. That docking scene had me on the edge of my seat.', 256),
(4, 6, 10.0, 'As a sci-fi fan, this is the pinnacle. The visualization of a black hole alone is worth watching. But the father-daughter story... I cried.', 198),
(2, 7, 9.0, 'The concept of dreams within dreams is executed brilliantly. The hallway fight scene is one of the best action sequences ever filmed.', 167),
(1, 11, 9.5, 'Heath Ledger''s Joker is the single greatest villain performance in cinema history. Every scene he''s in is electric.', 445),
(3, 11, 9.0, 'This elevated superhero movies to art. The interrogation scene between Batman and Joker is pure cinema gold.', 223),
(2, 16, 9.0, 'Bong Joon-ho created a film that works as comedy, thriller, and social commentary simultaneously. The twist had my jaw on the floor.', 312),
(5, 27, 9.5, 'Tarantino changed cinema forever with this film. The dialogue, the non-linear storytelling, the soundtrack - everything is perfection.', 289),
(4, 8, 8.5, 'The red pill/blue pill scene is one of the most iconic moments in film history. The action sequences were revolutionary for their time.', 156),
(1, 20, 8.5, 'Wes Anderson at his most whimsical and touching. Ralph Fiennes is incredible as Gustave. Every frame is a painting.', 134),
(3, 25, 9.0, 'The animation style alone makes this a masterpiece. Miles Morales is the best Spider-Man, fight me.', 201),
(5, 30, 8.5, 'Jim Carrey''s best dramatic performance. The concept is heartbreaking and beautiful. Made me rethink my own relationships.', 112),
(2, 22, 8.0, 'Jordan Peele redefined horror with this film. The social commentary is sharp and the scares are genuinely unsettling.', 178);

-- =====================================================
-- SAMPLE WATCHLIST ENTRIES
-- =====================================================
INSERT INTO watchlist (user_id, movie_id) VALUES
(1, 5), (1, 16), (1, 22),
(2, 6), (2, 10), (2, 25),
(3, 7), (3, 12), (3, 20),
(4, 1), (4, 11), (4, 27),
(5, 8), (5, 16), (5, 26);
