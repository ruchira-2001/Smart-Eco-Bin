<?php
/**
 * Telemetry Submission API
 * 
 * POST /api/telemetry_submit.php
 * 
 * Receives hardware telemetry data (Phase 2) or simulator data (Phase 1)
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
$required = ['binId', 'containerId', 'fillLevelPct', 'weightKg'];
$validationError = validateRequired($data, $required);

if ($validationError) {
    sendError($validationError);
}

$binId = sanitizeString($data['binId']);
$containerType = sanitizeString($data['containerId']);  // GREEN, YELLOW, or RED
$fillLevel = (float)$data['fillLevelPct'];
$weight = (float)$data['weightKg'];
$particleCount = isset($data['particleCount']) ? (int)$data['particleCount'] : 0;

// Validate fill level and weight
if ($fillLevel < 0 || $fillLevel > 100) {
    sendError('Fill level must be between 0 and 100');
}

if ($weight < 0) {
    sendError('Weight must be non-negative');
}

// Get database connection
$conn = getDBConnection();

if (!$conn) {
    sendError('Database connection failed', 500);
}

// Get container ID
$query = "SELECT id FROM containers WHERE bin_id = ? AND container_type = ? LIMIT 1";
$stmt = $conn->prepare($query);
$stmt->bind_param('ss', $binId, $containerType);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows === 0) {
    closeDBConnection($conn);
    sendError('Container not found', 404);
}

$container = $result->fetch_assoc();
$containerId = $container['id'];

// Determine container status
$status = getContainerStatus($fillLevel);

// Update container
$query = "UPDATE containers SET fill_level_pct = ?, weight_kg = ?, particle_count = ?, status = ?, last_updated = NOW() WHERE id = ?";
$stmt = $conn->prepare($query);
$stmt->bind_param('ddisi', $fillLevel, $weight, $particleCount, $status, $containerId);

if (!$stmt->execute()) {
    $error = $stmt->error;
    $stmt->close();
    closeDBConnection($conn);
    sendError('Update failed: ' . $error, 500);
}
$stmt->close();

// Update bin ping time
updateBinPing($conn, $binId);

// Generate auto-alert if needed
generateAutoAlert($conn, $binId, $containerId, $fillLevel, $containerType);

closeDBConnection($conn);

sendResponse(true, null, 'Telemetry updated successfully');
