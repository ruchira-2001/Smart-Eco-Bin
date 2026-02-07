<?php
/**
 * Technician Registration API
 * 
 * POST /api/register.php
 * 
 * Registers a new technician with bin assignment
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
$required = ['technicianId', 'userName', 'email', 'password', 'specificationArea', 'binId'];
$validationError = validateRequired($data, $required);

if ($validationError) {
    sendError($validationError);
}

// Sanitize inputs
$technicianId = sanitizeString($data['technicianId']);
$userName = sanitizeString($data['userName']);
$email = sanitizeString($data['email']);
$password = $data['password'];
$specificationArea = sanitizeString($data['specificationArea']);
$binId = sanitizeString($data['binId']);

// Validate email format
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    sendError('Invalid email format');
}

// Validate password length
if (strlen($password) < 6) {
    sendError('Password must be at least 6 characters');
}

// Get database connection
$conn = getDBConnection();

if (!$conn) {
    sendError('Database connection failed', 500);
}

// Check if technician ID already exists
$query = "SELECT id FROM technicians WHERE technician_id = ?";
$stmt = $conn->prepare($query);
$stmt->bind_param('s', $technicianId);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows > 0) {
    closeDBConnection($conn);
    sendError('Technician ID already exists');
}

// Check if email already exists
$query = "SELECT id FROM technicians WHERE email = ?";
$stmt = $conn->prepare($query);
$stmt->bind_param('s', $email);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows > 0) {
    closeDBConnection($conn);
    sendError('Email already registered');
}

// CHECK BIN ASSIGNMENT UNIQUENESS (Critical requirement)
$query = "SELECT id, full_name FROM technicians WHERE assigned_bin_id = ?";
$stmt = $conn->prepare($query);
$stmt->bind_param('s', $binId);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows > 0) {
    closeDBConnection($conn);
    sendError('This bin is already assigned. Please choose another.');
}

// Verify bin exists
$query = "SELECT bin_id FROM waste_bins WHERE bin_id = ?";
$stmt = $conn->prepare($query);
$stmt->bind_param('s', $binId);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows === 0) {
    closeDBConnection($conn);
    sendError('Invalid bin ID');
}

// Hash password
$passwordHash = hashPassword($password);

// Insert new technician
$query = "INSERT INTO technicians (technician_id, full_name, email, password_hash, specification_area, assigned_bin_id) VALUES (?, ?, ?, ?, ?, ?)";
$stmt = $conn->prepare($query);
$stmt->bind_param('ssssss', $technicianId, $userName, $email, $passwordHash, $specificationArea, $binId);

if ($stmt->execute()) {
    $newId = $stmt->insert_id;
    $stmt->close();
    closeDBConnection($conn);
    
    sendResponse(true, [
        'technician' => [
            'id' => $newId,
            'technicianId' => $technicianId,
            'email' => $email,
            'fullName' => $userName,
            'assignedBinId' => $binId
        ]
    ], 'Registration successful', 201);
} else {
    $error = $stmt->error;
    $stmt->close();
    closeDBConnection($conn);
    sendError('Registration failed: ' . $error, 500);
}
