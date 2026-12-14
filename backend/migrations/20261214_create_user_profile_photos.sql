-- Before applying:
-- 1. Export the full ontimein_db schema and data and verify the backup.
-- 2. Keep the export outside the TiDB cluster and outside the repository.
--
-- Profile images are stored separately from account rows so storage can later
-- be moved behind the profilePhotoStorage service without changing API access.
CREATE TABLE user_profile_photos (
  user_id CHAR(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  mime_type VARCHAR(32) NOT NULL,
  image_data MEDIUMBLOB NOT NULL,
  file_size INT UNSIGNED NOT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT fk_profile_photo_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);
