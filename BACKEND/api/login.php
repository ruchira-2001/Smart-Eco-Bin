<?php
/**
 * Technician Login API
 * 
 * POST /api/login.php
 * 
 * Authenticates technician and returns profile with assigned bin
 */

require_once '../config/database.php';
require_once '../utils/helpers.php';

setJSONHeaders();

// Only allow POST requests
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed', 405);
}

// Get JSON input
$data = getJSONInput();

if (!$data) {
    sendError('Invalid JSON input');
}

// Validate required fields
$required = ['identifier', 'password'];
$validationError = validateRequired($data, $required);

if ($validationError) {
    sendError($validationError);
}

$identifier = sanitizeString($data['identifier']);
$password = $data['password'];

// Get database connection
$conn = getDBConnection();

if (!$conn) {
    sendError('Database connection failed', 500);
}

// Find technician by email or technician_id
$query = "SELECT t.id, t.technician_id, t.full_name, t.email, t.password_hash, t.specification_area, t.assigned_bin_id,
                 w.bin_id, w.location_name, w.is_online, w.last_ping
          FROM technicians t
          LEFT JOIN waste_bins w ON t.assigned_bin_id = w.bin_id
          WHERE t.email = ? OR t.technician_id = ?
          LIMIT 1";

$stmt = $conn->prepare($query);
$stmt->bind_param('ss', $identifier, $identifier);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows === 0) {
    closeDBConnection($conn);
    sendError('Invalid credentials');
}

$user = $result->fetch_assoc();

// Verify password
if (!verifyPassword($password, $user['password_hash'])) {
    closeDBConnection($conn);
    sendError('Invalid credentials');
}

closeDBConnection($conn);

// Prepare response
sendResponse(true, [
    'technician' => [
        'id' => $user['id'],
        'technicianId' => $user['technician_id'],
        'fullName' => $user['full_name'],
        'email' => $user['email'],
        'specificationArea' => $user['specification_area'],
        'assignedBinId' => $user['assigned_bin_id']
    ],
    'bin' => [
        'binId' => $user['bin_id'],
        'location' => $user['location_name'],
        'isOnline' => (bool)$user['is_online'],
        'lastPing' => $user['last_ping']
    ]
], 'Login successful');
