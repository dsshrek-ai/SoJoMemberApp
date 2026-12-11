-- Choir App — schema for MyDataWorld
-- Run this in phpMyAdmin's SQL tab against the MyDataWorld database, AFTER
-- My Apps Hub's own api/schema.sql (this relies on the shared users/sessions/
-- apps/app_access tables, including the can_edit column, already existing).
--
-- Replaces the Google Sheets tabs entirely. Table names are prefixed
-- choir_ so they can't collide with another app's tables in this database.

CREATE TABLE IF NOT EXISTS users (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  username       VARCHAR(100) NOT NULL UNIQUE,
  password_hash  VARCHAR(255) NOT NULL,
  display_name   VARCHAR(100) NULL,
  created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS sessions (
  token       CHAR(64) PRIMARY KEY,
  user_id     INT NOT NULL,
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  expires_at  TIMESTAMP NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_schedule (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  entry_date      DATE NULL,
  time_text       VARCHAR(20) NULL,
  type            VARCHAR(50) NULL,
  title           VARCHAR(255) NULL,
  location        VARCHAR(255) NULL,
  parking_notes   TEXT NULL,
  entrance_notes  TEXT NULL,
  notes           TEXT NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_songs (
  id                    INT AUTO_INCREMENT PRIMARY KEY,
  title                 VARCHAR(255) NULL,
  rehearsal_track_url   VARCHAR(500) NULL,
  youtube_url           VARCHAR(500) NULL,
  last_rehearsed_date   DATE NULL,
  status                VARCHAR(50) NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_lyrics (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  song_title   VARCHAR(255) NULL,
  part         VARCHAR(100) NULL,
  lyrics_text  TEXT NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_announcements (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  entry_date  DATE NULL,
  author      VARCHAR(100) NULL,
  message     TEXT NULL,
  pinned      VARCHAR(5) NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_volunteer_tasks (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  entry_date    DATE NULL,
  task_name     VARCHAR(255) NULL,
  slots_needed  INT NOT NULL DEFAULT 0
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_volunteer_signups (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  entry_date       DATE NULL,
  task_name        VARCHAR(255) NULL,
  volunteer_name   VARCHAR(255) NULL,
  phone_number     VARCHAR(30) NULL,
  signed_up_at     DATETIME NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Position matches the fixed list used by the SOJO roster app (kept in sync
-- by convention, not a foreign key -- the two apps' data stores are separate).
CREATE TABLE IF NOT EXISTS choir_absences (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  entry_date   DATE NULL,
  member_name  VARCHAR(255) NULL,
  position     VARCHAR(20) NULL,
  note         TEXT NULL,
  reported_at  DATETIME NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- SCHEMA CHANGE: email-based member identification ----------
-- Run once. volunteer.html and absent.html now look the member up by email
-- against the SOJO roster app's Google Sheet (via its Apps Script Web App --
-- see APPS_SCRIPT_URL in config.php) to auto-fill name/phone/position, and
-- record the email alongside whatever was actually submitted (the member can
-- still edit the auto-filled fields, so what's stored here isn't guaranteed
-- to equal the roster's own values). Absences didn't collect a phone number
-- at all before this -- added here as its own column, same as signups.

ALTER TABLE choir_volunteer_signups ADD COLUMN email VARCHAR(255) NULL AFTER phone_number;
ALTER TABLE choir_absences          ADD COLUMN email VARCHAR(255) NULL AFTER position;
ALTER TABLE choir_absences          ADD COLUMN phone_number VARCHAR(30) NULL AFTER email;

-- Section leader's phone, for the new tap-to-call/text button on the My Info
-- page (mirrors sojo-app's Call/Text/Email buttons on a singer's own contact
-- info). Nullable -- populate via admin.html same as leader_name/leader_email.
ALTER TABLE choir_section_leaders ADD COLUMN leader_phone VARCHAR(20) NULL AFTER leader_email;

-- Start time for a volunteer task, so several setups on the same date list in
-- the order they happen. Stored pre-formatted as "7:00 PM" text, same as
-- choir_schedule.time_text. Nullable -- untimed tasks sort after timed ones.
ALTER TABLE choir_volunteer_tasks ADD COLUMN time_text VARCHAR(20) NULL AFTER entry_date;

CREATE TABLE IF NOT EXISTS choir_recognition (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  entry_date   DATE NULL,
  member_name  VARCHAR(255) NULL,
  message      TEXT NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_sponsors (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  sponsor_name  VARCHAR(255) NULL,
  logo_url      VARCHAR(500) NULL,
  message       TEXT NULL,
  tier          VARCHAR(50) NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Key/Value settings (WelcomeMessage, DonationURL, NewMemberFormURL,
-- AuditionInfoText, AuditionFormURL, InstructionsText, DirectorEmail).
-- No more AdminPassword row -- admin access is MyDataWorld app_access now.
CREATE TABLE IF NOT EXISTS choir_settings (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  setting_key    VARCHAR(100) NOT NULL UNIQUE,
  setting_value  TEXT NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Who gets emailed when someone in a given Position reports an absence.
-- Position values match the SOJO roster app's POSITIONS list.
CREATE TABLE IF NOT EXISTS choir_section_leaders (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  position      VARCHAR(20) NOT NULL UNIQUE,
  leader_name   VARCHAR(100) NULL,
  leader_email  VARCHAR(255) NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Grant yourself (and any section leaders/co-admins) access to the admin panel
-- once you've signed up through My Apps Hub -- otherwise nobody can get in.
-- INSERT INTO app_access (user_id, app_id)
-- SELECT u.id, a.id FROM users u, apps a
-- WHERE u.username = 'you@example.com' AND a.app_key = 'choir-admin-panel';

-- A multi-choir design (choirs/choir_access tables, choir_id on every
-- choir_* table) was drafted and then abandoned the same day, before any of
-- it was ever actually run against this database -- see ROADMAP.md for the
-- story. Nothing below references choir_id; if multi-choir support is ever
-- revisited, design it fresh rather than assuming any of that draft applies.

-- ---------- SCHEMA CHANGE: configurable nav + Documents page ----------
-- Run once -- the INSERT INTO choir_nav_items seed rows below have no
-- unique constraint stopping a second run from duplicating them.
--
-- Nav links shown across every member-facing page are now admin-editable
-- (label/target page/order/visibility) instead of hardcoded HTML repeated
-- on all 12 pages. Documents is a new page listing links to PDFs/downloads,
-- following the same "just a URL, not a hosted file" pattern as Songs'
-- RehearsalTrackURL/YouTubeURL and Sponsors' LogoURL.

CREATE TABLE IF NOT EXISTS choir_nav_items (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  label       VARCHAR(100) NOT NULL,
  page_file   VARCHAR(100) NOT NULL,
  sort_order  INT NOT NULL DEFAULT 0,
  visible     TINYINT(1) NOT NULL DEFAULT 1
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO choir_nav_items (label, page_file, sort_order) VALUES
  ('Home',              'index.html',         10),
  ('Countdown',         'countdown.html',      20),
  ('Announcements',     'announcements.html',  30),
  ('Schedule',          'schedule.html',       40),
  ('Volunteer',         'volunteer.html',      50),
  ('Songs',             'songs.html',          60),
  ('Documents',         'documents.html',      65),
  ('Report Absence',    'absent.html',         70),
  ('My Info',           'myinfo.html',         80),
  ('Recognition',       'recognition.html',    90),
  ('Sponsors & Giving', 'sponsors.html',       100),
  ('Join Us',           'join.html',           110),
  ('Instructions',      'instructions.html',   120);

CREATE TABLE IF NOT EXISTS choir_documents (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  title       VARCHAR(255) NOT NULL,
  url         VARCHAR(500) NOT NULL,
  category    VARCHAR(100) NULL,
  sort_order  INT NOT NULL DEFAULT 0
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- SCHEMA CHANGE: per-song part tracks + director notes ----------
-- Run once. Unlike every other URL column in this schema, these files are
-- real uploads (FTP'd into a per-song folder on the same host as api.php),
-- not pasted links -- FolderSlug + FileName let api.php build the real URL
-- from SONG_FILES_BASE_URL (see config.php) instead of storing one.

ALTER TABLE choir_songs ADD COLUMN folder_slug VARCHAR(100) NULL AFTER title;

CREATE TABLE IF NOT EXISTS choir_song_files (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  song_id     INT NOT NULL,
  file_type   ENUM('Track','Document') NOT NULL DEFAULT 'Track',
  part_label  VARCHAR(100) NULL,
  filename    VARCHAR(255) NOT NULL,
  sort_order  INT NOT NULL DEFAULT 0,
  FOREIGN KEY (song_id) REFERENCES choir_songs(id) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- SCHEMA CHANGE: song display order ----------
-- Run once. The Song Library was ordered by row id (insertion order). This adds
-- an admin-set Sequence so the director can put songs in a deliberate order
-- (e.g. concert running order). Songs left at 0 fall to the bottom, in title
-- order; numbered songs sort ascending above them. Edit it in admin.html under
-- Songs.

ALTER TABLE choir_songs ADD COLUMN sequence INT NOT NULL DEFAULT 0 AFTER status;

-- ---------- SCHEMA CHANGE: Homework page ----------
-- Run once. Assignments from the director, modeled on choir_announcements.
-- due_date is optional (NULL = "No due date"); pinned is 'Y'/'N' text like
-- choir_announcements.pinned; visible is Show (1) / Hide (0), and hidden rows
-- are never sent to members. Message supports the same *italic* / **bold** /
-- # heading formatting as every other admin-entered text.

CREATE TABLE IF NOT EXISTS choir_homework (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  due_date    DATE NULL,
  title       VARCHAR(255) NULL,
  message     TEXT NULL,
  pinned      VARCHAR(5) NULL,
  visible     TINYINT(1) NOT NULL DEFAULT 1
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO choir_nav_items (label, page_file, sort_order) VALUES
  ('Homework', 'homework.html', 35);

-- Only if choir_homework was already created before the Show/Hide column:
-- ALTER TABLE choir_homework ADD COLUMN visible TINYINT(1) NOT NULL DEFAULT 1;

-- ---------- SCHEMA CHANGE: complimentary concert tickets ----------
-- Run once (the INSERTs below aren't guarded against a second run).
-- Singers request 1-2 free tickets per showing on tickets.html until the
-- showing's claim_deadline; the lobby attendant hands them out on desk.html.
-- Each handout is a row in choir_ticket_pickups; Undo stamps undone_at
-- instead of deleting, so mistakes stay visible in the history.

CREATE TABLE IF NOT EXISTS choir_ticket_shows (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  title           VARCHAR(255) NOT NULL,
  show_date       DATE NULL,
  time_text       VARCHAR(20) NULL,          -- "2:00 PM", same format as choir_schedule
  capacity        INT NOT NULL DEFAULT 200,  -- free tickets available for this showing
  claim_deadline  DATE NULL,                 -- last day singers can request/return
  sort_order      INT NOT NULL DEFAULT 0
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- One row per singer per showing; quantity 0 means they returned them all.
CREATE TABLE IF NOT EXISTS choir_ticket_requests (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  show_id      INT NOT NULL,
  email        VARCHAR(255) NOT NULL,
  member_name  VARCHAR(255) NOT NULL,
  quantity     INT NOT NULL DEFAULT 0,
  updated_at   DATETIME NULL,
  UNIQUE KEY uq_show_email (show_id, email),
  KEY (show_id)
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS choir_ticket_pickups (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  show_id         INT NOT NULL,
  email           VARCHAR(255) NOT NULL,
  member_name     VARCHAR(255) NOT NULL,
  quantity        INT NOT NULL,
  handed_out_by   VARCHAR(255) NULL,
  handed_out_at   DATETIME NOT NULL,
  undone_at       DATETIME NULL,
  undone_by       VARCHAR(255) NULL,
  KEY (show_id, email)
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- The two showings, both on December 5 (adjust anything later in the admin
-- panel under TicketShows).
INSERT INTO choir_ticket_shows (title, show_date, time_text, capacity, claim_deadline, sort_order) VALUES
  ('Sounds of the Season', '2026-12-05', '2:00 PM', 200, '2026-11-15', 10),
  ('Sounds of the Season', '2026-12-05', '7:00 PM', 200, '2026-11-15', 20);

-- How many free tickets one singer may hold across all showings.
INSERT INTO choir_settings (setting_key, setting_value) VALUES ('TicketsPerSinger', '2');

INSERT INTO choir_nav_items (label, page_file, sort_order) VALUES ('Tickets', 'tickets.html', 45);

-- The lobby desk (desk.html) needs its own My Apps Hub grant, so volunteers
-- don't get the whole admin panel. Admin Panel users can open it too.
INSERT INTO apps (app_key, name, is_public, description, icon_emoji, icon_color_class, launch_url, sso_enabled) VALUES
  ('sojo-ticket-desk', 'SoJo Ticket Desk', 0,
   'Lobby desk for handing out singers'' complimentary concert tickets.',
   '🎟️', 'icon-rose', 'https://dsshrek-ai.github.io/SoJoMemberApp/desk.html', 1)
ON DUPLICATE KEY UPDATE name = VALUES(name), description = VALUES(description), launch_url = VALUES(launch_url);

-- Grant a lobby attendant (change the username):
-- INSERT INTO app_access (user_id, app_id)
-- SELECT u.id, a.id FROM users u JOIN apps a ON a.app_key = 'sojo-ticket-desk'
-- WHERE u.username = 'attendant@example.com'
-- ON DUPLICATE KEY UPDATE user_id = app_access.user_id;

-- ---------- SCHEMA CHANGE: tickets requested for another singer ----------
-- SOJO Membership app users (section leaders) can request tickets for a singer
-- from that singer's profile.
-- entered_by is the login that last changed the request (the singer
-- themselves, or whoever did it for them). Run before uploading api.php.
ALTER TABLE choir_ticket_requests ADD COLUMN entered_by VARCHAR(255) NULL AFTER quantity;

-- ---------- SCHEMA CHANGE: Tabernacle performance question ----------
-- The welcome page asks each singer whether they're attending the Tabernacle
-- performance. A "No" leaves their cell number out of the SOJO Membership
-- app's Text Groups (choir-api `tabernacleNotAttending`). One row per singer,
-- keyed by their login email; answering again just changes it.
-- The question wording is the TabernacleQuestion setting; clear its value in
-- the admin panel to stop asking. Run before uploading api.php.
CREATE TABLE IF NOT EXISTS choir_tabernacle_rsvp (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  email        VARCHAR(255) NOT NULL UNIQUE,
  member_name  VARCHAR(255) NOT NULL,
  attending    TINYINT(1) NOT NULL,
  answered_at  DATETIME NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO choir_settings (setting_key, setting_value)
VALUES ('TabernacleQuestion', 'Are you going to attend the Tabernacle performance?')
ON DUPLICATE KEY UPDATE setting_key = setting_key;
