<?php
/**
 * Complaints API
 * 
 * GET  /api/complaints.php?binId=BIN001
 * POST /api/complaints.php (update complaint status)
 * 
 * Manages public complaints for bins
 */

require_once '../config/database.php';
require_once '../utils/helpers.php';

setJSONHeaders();

$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    handleGetComplaints();
} elseif ($method === 'POST') {
    handleUpdateComplaint();
} else {
    sendError('Method not allowed', 405);
}

/**
 * Handle GET request - Fetch complaints
 */
function handleGetComplaints() {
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
        $query = "SELECT id, bin_id, category, description, status, assigned_to, resolved_note, submitted_at, resolved_at
                  FROM complaints
                  WHERE bin_id = ? AND status = ?
                  ORDER BY submitted_at DESC";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('ss', $binId, $status);
    } else {
        $query = "SELECT id, bin_id, category, description, status, assigned_to, resolved_note, submitted_at, resolved_at
                  FROM complaints
                  WHERE bin_id = ?
                  ORDER BY submitted_at DESC";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('s', $binId);
    }
    
    $stmt->execute();
    $result = $stmt->get_result();
    $stmt->close();
    
    $complaints = [];
    while ($row = $result->fetch_assoc()) {
        $complaints[] = [
            'id' => (int)$row['id'],
            'binId' => $row['bin_id'],
            'category' => $row['category'],
            'description' => $row['description'],
            'status' => $row['status'],
            'assignedTo' => $row['assigned_to'] ? (int)$row['assigned_to'] : null,
            'resolvedNote' => $row['resolved_note'],
            'submittedAt' => $row['submitted_at'],
            'resolvedAt' => $row['resolved_at']
        ];
    }
    
    closeDBConnection($conn);
    
    sendResponse(true, ['complaints' => $complaints, 'count' => count($complaints)]);
}

/**
 * Handle POST request - Update complaint status
 */
function handleUpdateComplaint() {
    // Get JSON input
    $data = getJSONInput();
    
    if (!$data) {
        sendError('Invalid JSON input');
    }
    
    // Validate required fields
    $required = ['complaintId', 'status'];
    $validationError = validateRequired($data, $required);
    
    if ($validationError) {
        sendError($validationError);
    }
    
    $complaintId = (int)$data['complaintId'];
    $status = sanitizeString($data['status']);
    $technicianId = isset($data['technicianId']) ? (int)$data['technicianId'] : null;
    $resolvedNote = isset($data['resolvedNote']) ? sanitizeString($data['resolvedNote']) : null;
    
    // Validate status
    $validStatuses = ['NEW', 'IN_PROGRESS', 'RESOLVED'];
    if (!in_array($status, $validStatuses)) {
        sendError('Invalid status. Must be NEW, IN_PROGRESS, or RESOLVED');
    }
    
    // Get database connection
    $conn = getDBConnection();
    
    if (!$conn) {
        sendError('Database connection failed', 500);
    }
    
    if ($status === 'RESOLVED') {
        $query = "UPDATE complaints SET status = ?, assigned_to = ?, resolved_note = ?, resolved_at = NOW() WHERE id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('sisi', $status, $technicianId, $resolvedNote, $complaintId);
    } elseif ($status === 'IN_PROGRESS') {
        $query = "UPDATE complaints SET status = ?, assigned_to = ? WHERE id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('sii', $status, $technicianId, $complaintId);
    } else {
        $query = "UPDATE complaints SET status = ? WHERE id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param('si', $status, $complaintId);
    }
    
    if ($stmt->execute()) {
        $stmt->close();
        closeDBConnection($conn);
        sendResponse(true, null, 'Complaint updated successfully');
    } else {
        $error = $stmt->error;
        $stmt->close();
        closeDBConnection($conn);
        sendError('Update failed: ' . $error, 500);
    }
}
