<?php
/**
 * Utility Helper Functions
 */

/**
 * Set JSON headers and enable CORS
 */
function setJSONHeaders() {
    header('Content-Type: application/json');
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization');
    
    // Handle preflight requests
    if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
        http_response_code(200);
        exit();
    }
}

/**
 * Send JSON response
 * 
 * @param bool $success Success status
 * @param mixed $data Data to send
 * @param string $message Optional message
 * @param int $httpCode HTTP status code
 */
function sendResponse($success, $data = null, $message = '', $httpCode = 200) {
    http_response_code($httpCode);
    
    $response = ['success' => $success];
    
    if ($message) {
        $response['message'] = $message;
    }
    
    if ($data !== null) {
        if (is_array($data) && isset($data[0])) {
            // If data is an array, merge it into response
            $response = array_merge($response, $data[0]);
        } else {
            $response = array_merge($response, (array)$data);
        }
    }
    
    echo json_encode($response);
    exit();
}

/**
 * Send error response
 * 
 * @param string $message Error message
 * @param int $httpCode HTTP status code
 */
function sendError($message, $httpCode = 400) {
    sendResponse(false, null, $message, $httpCode);
}

/**
 * Get JSON input from request body
 * 
 * @return array|null Decoded JSON data or null on failure
 */
function getJSONInput() {
    $input = file_get_contents('php://input');
    $data = json_decode($input, true);
    
    if (json_last_error() !== JSON_ERROR_NONE) {
        return null;
    }
    
    return $data;
}

/**
 * Validate required fields
 * 
 * @param array $data Input data
 * @param array $required Required field names
 * @return string|null Error message or null if valid
 */
function validateRequired($data, $required) {
    foreach ($required as $field) {
        if (!isset($data[$field]) || trim($data[$field]) === '') {
            return "Missing required field: $field";
        }
    }
    return null;
}

/**
 * Hash password using bcrypt
 * 
 * @param string $password Plain text password
 * @return string Hashed password
 */
function hashPassword($password) {
    return password_hash($password, PASSWORD_BCRYPT);
}

/**
 * Verify password
 * 
 * @param string $password Plain text password
 * @param string $hash Hashed password
 * @return bool True if valid
 */
function verifyPassword($password, $hash) {
    return password_verify($password, $hash);
}

/**
 * Sanitize string input
 * 
 * @param string $input Input string
 * @return string Sanitized string
 */
function sanitizeString($input) {
    return htmlspecialchars(trim($input), ENT_QUOTES, 'UTF-8');
}

/**
 * Generate alert based on container status
 * 
 * @param mysqli $conn Database connection
 * @param string $binId Bin ID
 * @param int $containerId Container ID
 * @param float $fillLevel Fill level percentage
 * @param string $containerType Container type (GREEN/YELLOW/RED)
 */
function generateAutoAlert($conn, $binId, $containerId, $fillLevel, $containerType) {
    // Check if alert already exists for this container
    $checkQuery = "SELECT id FROM alerts WHERE bin_id = ? AND container_id = ? AND status != 'RESOLVED' LIMIT 1";
    $stmt = $conn->prepare($checkQuery);
    $stmt->bind_param('si', $binId, $containerId);
    $stmt->execute();
    $result = $stmt->get_result();
    $stmt->close();
    
    // If alert already exists, don't create duplicate
    if ($result->num_rows > 0) {
        return;
    }
    
    $severity = '';
    $message = '';
    $alertType = 'BIN_FULL';
    
    if ($fillLevel >= 90) {
        $severity = 'HIGH';
        $riskDesc = ($containerType === 'RED') ? 'hazardous waste' : 'general waste';
        $message = "$containerType container is full (" . number_format($fillLevel, 1) . "%). Immediate attention required for $riskDesc disposal.";
    } elseif ($fillLevel >= 70) {
        $severity = 'MEDIUM';
        $message = "$containerType container is nearly full (" . number_format($fillLevel, 1) . "%). Scheduled emptying recommended.";
    } else {
        return; // No alert needed
    }
    
    $query = "INSERT INTO alerts (bin_id, container_id, alert_type, severity, message, status) VALUES (?, ?, ?, ?, ?, 'NEW')";
    $stmt = $conn->prepare($query);
    $stmt->bind_param('sisss', $binId, $containerId, $alertType, $severity, $message);
    $stmt->execute();
    $stmt->close();
}

/**
 * Update bin online status
 * 
 * @param mysqli $conn Database connection
 * @param string $binId Bin ID
 */
function updateBinPing($conn, $binId) {
    $query = "UPDATE waste_bins SET last_ping = NOW(), is_online = TRUE WHERE bin_id = ?";
    $stmt = $conn->prepare($query);
    $stmt->bind_param('s', $binId);
    $stmt->execute();
    $stmt->close();
}

/**
 * Update container status based on fill level
 * 
 * @param float $fillLevel Fill level percentage
 * @return string Status (NORMAL, NEARLY_FULL, FULL)
 */
function getContainerStatus($fillLevel) {
    if ($fillLevel >= 90) {
        return 'FULL';
    } elseif ($fillLevel >= 70) {
        return 'NEARLY_FULL';
    } else {
        return 'NORMAL';
    }
}
