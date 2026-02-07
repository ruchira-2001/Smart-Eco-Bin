<?php
/**
 * Waste Items API
 * 
 * GET /api/waste_items.php?binId=BIN001&containerType=RED&limit=10
 * 
 * Returns recent waste items for a specific container
 */

require_once '../config/database.php';
require_once '../utils/helpers.php';

setJSONHeaders();

// Only allow GET requests
if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    sendError('Method not allowed', 405);
}

// Get parameters
if (!isset($_GET['binId']) || trim($_GET['binId']) === '') {
    sendError('Missing required parameter: binId');
}

if (!isset($_GET['containerType']) || trim($_GET['containerType']) === '') {
    sendError('Missing required parameter: containerType');
}

$binId = sanitizeString($_GET['binId']);
$containerType = sanitizeString($_GET['containerType']);
$limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 10;

// Validate container type
$validTypes = ['GREEN', 'YELLOW', 'RED'];
if (!in_array($containerType, $validTypes)) {
    sendError('Invalid container type. Must be GREEN, YELLOW, or RED');
}

// Validate limit
if ($limit < 1 || $limit > 100) {
    $limit = 10;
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

// Get waste items for this container
$query = "SELECT id, item_name, category, hazards_probability, classification_confidence, detected_at
          FROM waste_items
          WHERE container_id = ?
          ORDER BY detected_at DESC
          LIMIT ?";

$stmt = $conn->prepare($query);
$stmt->bind_param('ii', $containerId, $limit);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

$items = [];
while ($row = $result->fetch_assoc()) {
    $items[] = [
        'id' => (int)$row['id'],
        'itemName' => $row['item_name'],
        'category' => $row['category'],
        'hazardsProbability' => $row['hazards_probability'],
        'classificationConfidence' => $row['classification_confidence'] ? (float)$row['classification_confidence'] : null,
        'detectedAt' => $row['detected_at']
    ];
}

closeDBConnection($conn);

// Send response
sendResponse(true, [
    'items' => $items,
    'count' => count($items)
]);
