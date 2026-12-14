import assert from 'node:assert/strict';
import test from 'node:test';

import {
  detectImageMimeType,
  saveProfilePhoto,
} from '../src/services/profilePhotoStorage.js';

test('detects JPEG, PNG, and WebP signatures', () => {
  assert.equal(
    detectImageMimeType(Buffer.from([0xff, 0xd8, 0xff])),
    'image/jpeg',
  );
  assert.equal(
    detectImageMimeType(
      Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    ),
    'image/png',
  );
  assert.equal(
    detectImageMimeType(
      Buffer.from('RIFF0000WEBP', 'ascii'),
    ),
    'image/webp',
  );
});

test('rejects unsupported and oversized profile photos before storage', async () => {
  await assert.rejects(saveProfilePhoto('test-user', Buffer.from('text')), {
    statusCode: 415,
  });
  await assert.rejects(
    saveProfilePhoto('test-user', Buffer.alloc(2 * 1024 * 1024 + 1)),
    { statusCode: 413 },
  );
});
