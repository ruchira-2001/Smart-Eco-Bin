<?php
/**
 * Public Complaint Submission API
 * 
 * POST /api/public/complaint_submit.php
 * 
 * Receives complaints from Google Forms via Apps Script
 * No authentication required (public endpoint)
 */

require_once '../../config/database.php';
require_once '../../utils/helpers.php';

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
$required = ['binId', 'category', 'description'];
$validationError = validateRequired($data, $required);

if ($validationError) {
    sendError($validationError);
}

$binId = sanitizeString($data['binId']);
$category = sanitizeString($data['category']);
$description = sanitizeString($data['description']);

// Validate category
$validCategories = ['BIN_DAMAGED', 'BIN_FULL', 'ODOR', 'OTHER'];
if (!in_array($category, $validCategories)) {
    sendError('Invalid category');
}

// Get database connection
$conn = getDBConnection();

if (!$conn) {
    sendError('Database connection failed', 500);
}

// Verify bin exists
$query = "SELECT bin_id FROM waste_bins WHERE bin_id = ? LIMIT 1";
$stmt = $conn->prepare($query);
$stmt->bind_param('s', $binId);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows === 0) {
    closeDBConnection($conn);
    sendError('Invalid bin ID', 404);
}

// Insert complaint
$query = "INSERT INTO complaints (bin_id, category, description, status) VALUES (?, ?, ?, 'NEW')";
$stmt = $conn->prepare($query);
$stmt->bind_param('sss', $binId, $category, $description);

if ($stmt->execute()) {
    $complaintId = $stmt->insert_id;
    $stmt->close();
    closeDBConnection($conn);
    
    sendResponse(true, ['complaintId' => $complaintId], 'Complaint submitted successfully', 201);
} else {
    $error = $stmt->error;
    $stmt->close();
    closeDBConnection($conn);
    sendError('Submission failed: ' . $error, 500);
}
