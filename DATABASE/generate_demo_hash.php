<?php
/**
 * Generate Password Hash for Demo Account
 * 
 * Run: php database/generate_demo_hash.php
 */

// Demo password
$password = 'rusl123';

// Generate bcrypt hash
$hash = password_hash($password, PASSWORD_BCRYPT);

echo "===========================================\n";
echo "Demo Account Password Hash Generator\n";
echo "===========================================\n\n";
echo "Password: $password\n";
echo "Hash: $hash\n\n";
echo "Copy the hash above and use it in seed_data.sql\n";
echo "for the demo technician account.\n\n";

// Verify it works
if (password_verify($password, $hash)) {
    echo "✓ Verification successful!\n";
} else {
    echo "✗ Verification failed!\n";
}
