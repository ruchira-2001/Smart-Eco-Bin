<?php
/**
 * Alerts API
 * 
 * GET  /api/alerts.php?binId=BIN001&status=NEW
 * POST /api/alerts.php (update alert status)
 * 
 * Manages alerts for bins
 */

require_once '../config/database.php';
require_once '../utils/helpers.php';

setJSONHeaders();

$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    handleGetAlerts();
} elseif ($method === 'POST') {
    handleUpdateAlert();
} else {
    sendError('Method not allowed', 405);
}

/**
 * Handle GET request - Fetch alerts
 */
function handleGetAlerts() {
    // Get parameters
    if (!isset($_GET['binId']) || trim($_GET['binId']) === '') {
        sendError('Missing required parameter: binId');
    }
    
    $binId = sanitizeString($_GET['binId']);
    $status = isset($_GET['status']) ? sanitizeString($_GET['status']) : null;
    
    // Get database connection
    $conn = getDBConnection();
    
    if (!$conn) {
        sendError('Database connection failed', 500);
    }
    
    // Build query
    if ($status) {
        $query = "SELECT a.id, a.bin_id, c.container_type, a.alert_type, a.severity, a.message, a.status, 
                         a.acknowledged_at, a.resolved_at, a.resolution_note, a.created_at
                  FROM alerts a
                  LEFT JOIN containers c ON a.container_id = c.id
                  WHERE a.bin_id = ? AND a.status = ?
                  ORDER BY a.created_at DESC";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('ss', $binId, $status);
    } else {
        $query = "SELECT a.id, a.bin_id, c.container_type, a.alert_type, a.severity, a.message, a.status,
                         a.acknowledged_at, a.resolved_at, a.resolution_note, a.created_at
                  FROM alerts a
                  LEFT JOIN containers c ON a.container_id = c.id
                  WHERE a.bin_id = ?
                  ORDER BY a.created_at DESC";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('s', $binId);
    }
    
    $stmt->execute();
    $result = $stmt->get_result();
    $stmt->close();
    
    $alerts = [];
    while ($row = $result->fetch_assoc()) {
        $alerts[] = [
            'id' => (int)$row['id'],
            'binId' => $row['bin_id'],
            'containerType' => $row['container_type'],
            'alertType' => $row['alert_type'],
            'severity' => $row['severity'],
            'message' => $row['message'],
            'status' => $row['status'],
            'acknowledgedAt' => $row['acknowledged_at'],
            'resolvedAt' => $row['resolved_at'],
            'resolutionNote' => $row['resolution_note'],
            'createdAt' => $row['created_at']
        ];
    }
    
    closeDBConnection($conn);
    
    sendResponse(true, ['alerts' => $alerts, 'count' => count($alerts)]);
}

/**
 * Handle POST request - Update alert status
 */
function handleUpdateAlert() {
    // Get JSON input
    $data = getJSONInput();
    
    if (!$data) {
        sendError('Invalid JSON input');
    }
    
    // Validate required fields
    $required = ['alertId', 'action', 'technicianId'];
    $validationError = validateRequired($data, $required);
    
    if ($validationError) {
        sendError($validationError);
    }
    
    $alertId = (int)$data['alertId'];
    $action = sanitizeString($data['action']);
    $technicianId = (int)$data['technicianId'];
    
    // Validate action
    $validActions = ['acknowledge', 'resolve'];
    if (!in_array($action, $validActions)) {
        sendError('Invalid action. Must be "acknowledge" or "resolve"');
    }
    
    // Get database connection
    $conn = getDBConnection();
    
    if (!$conn) {
        sendError('Database connection failed', 500);
    }
    
    if ($action === 'acknowledge') {
        $query = "UPDATE alerts SET status = 'ACKNOWLEDGED', acknowledged_by = ?, acknowledged_at = NOW() WHERE id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('ii', $technicianId, $alertId);
    } else {
        // Resolve
        $resolutionNote = isset($data['resolutionNote']) ? sanitizeString($data['resolutionNote']) : '';
        $query = "UPDATE alerts SET status = 'RESOLVED', resolved_by = ?, resolved_at = NOW(), resolution_note = ? WHERE id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('isi', $technicianId, $resolutionNote, $alertId);
    }
    
    if ($stmt->execute()) {
        $stmt->close();
        closeDBConnection($conn);
        sendResponse(true, null, 'Alert updated successfully');
    } else {
        $error = $stmt->error;
        $stmt->close();
        closeDBConnection($conn);
        sendError('Update failed: ' . $error, 500);
    }
}
