<?php
/**
 * Bin Status API
 * 
 * GET /api/bin_status.php?binId=BIN001
 * 
 * Returns current status of all containers for a specific bin
 */

require_once '../config/database.php';
require_once '../utils/helpers.php';

setJSONHeaders();

// Only allow GET requests
if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    sendError('Method not allowed', 405);
}

// Get bin ID from query parameter
if (!isset($_GET['binId']) || trim($_GET['binId']) === '') {
    sendError('Missing required parameter: binId');
}

$binId = sanitizeString($_GET['binId']);

// Get database connection
$conn = getDBConnection();

if (!$conn) {
    sendError('Database connection failed', 500);
}

// Get bin information
$query = "SELECT bin_id, location_name, is_online, last_ping FROM waste_bins WHERE bin_id = ? LIMIT 1";
$stmt = $conn->prepare($query);
$stmt->bind_param('s', $binId);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

if ($result->num_rows === 0) {
    closeDBConnection($conn);
    sendError('Bin not found', 404);
}

$bin = $result->fetch_assoc();

// Get all containers for this bin
$query = "SELECT id, container_type, risk_level, fill_level_pct, weight_kg, particle_count, status, last_updated
          FROM containers
          WHERE bin_id = ?
          ORDER BY FIELD(container_type, 'GREEN', 'YELLOW', 'RED')";

$stmt = $conn->prepare($query);
$stmt->bind_param('s', $binId);
$stmt->execute();
$result = $stmt->get_result();
$stmt->close();

$containers = [];
while ($row = $result->fetch_assoc()) {
    $containers[] = [
        'id' => (int)$row['id'],
        'type' => $row['container_type'],
        'riskLevel' => $row['risk_level'],
        'fillLevelPct' => (float)$row['fill_level_pct'],
        'weightKg' => (float)$row['weight_kg'],
        'particleCount' => (int)$row['particle_count'],
        'status' => $row['status'],
        'lastUpdated' => $row['last_updated']
    ];
}

closeDBConnection($conn);

// Send response
sendResponse(true, [
    'bin' => [
        'binId' => $bin['bin_id'],
        'location' => $bin['location_name'],
        'isOnline' => (bool)$bin['is_online'],
        'lastPing' => $bin['last_ping']
    ],
    'containers' => $containers
]);
