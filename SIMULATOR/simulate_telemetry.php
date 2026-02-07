<?php
/**
 * Smart Eco-Bin Telemetry Simulator
 * 
 * Phase 1: Simulates hardware telemetry data
 * 
 * Run this script continuously or via cron every 30 seconds:
 * php simulator/simulate_telemetry.php
 * 
 * Or run in loop mode:
 * php simulator/simulate_telemetry.php loop
 */

require_once __DIR__ . '/../backend/config/database.php';
require_once __DIR__ . '/../backend/utils/helpers.php';

// Configuration
define('UPDATE_INTERVAL', 30); // seconds
define('WASTE_ITEM_PROBABILITY', 0.20); // 20% chance per container per cycle

// Container fill rate per update (percentage points)
define('GREEN_FILL_RATE', 0.8);   // Slowest (general waste)
define('YELLOW_FILL_RATE', 1.2);  // Medium (recyclables)
define('RED_FILL_RATE', 0.3);     // Slowest (hazardous is rare)

// Waste item categories by container type
$containerCategories = [
    'GREEN' => ['Plastic', 'Paper', 'Organic', 'General'],
    'YELLOW' => ['Metal', 'Glass', 'Recyclable Plastic', 'Cardboard'],
    'RED' => ['E-Waste', 'Battery', 'Chemical Container', 'Toxic Material']
];

// Sample item names
$wasteItems = [
    'GREEN' => ['Plastic Bottle', 'Paper Cup', 'Food Wrapper', 'Cardboard Box', 'Tissue Paper', 'Disposable Plate'],
    'YELLOW' => ['Aluminum Can', 'Glass Bottle', 'Tin Can', 'Plastic Container', 'Paper Carton', 'Metal Scrap'],
    'RED' => ['Lithium Battery', 'Circuit Board', 'LED Bulb', 'Old Smartphone', 'Laptop Battery', 'Mercury Thermometer', 'Chemical Container']
];

echo "===========================================\n";
echo "Smart Eco-Bin Telemetry Simulator\n";
echo "===========================================\n\n";

// Check if running in loop mode
$loopMode = (isset($argv[1]) && $argv[1] === 'loop');

if ($loopMode) {
    echo "Running in CONTINUOUS mode. Press Ctrl+C to stop.\n";
    echo "Updating every " . UPDATE_INTERVAL . " seconds...\n\n";
} else {
    echo "Running in SINGLE-UPDATE mode.\n\n";
}

do {
    $startTime = time();
    echo "[" . date('Y-m-d H:i:s') . "] Starting telemetry update cycle...\n";
    
    $conn = getDBConnection();
    
    if (!$conn) {
        echo "ERROR: Database connection failed!\n";
        exit(1);
    }
    
    // Get all containers
    $query = "SELECT c.id, c.bin_id, c.container_type, c.fill_level_pct, c.weight_kg, c.max_capacity_kg, c.particle_count
              FROM containers c
              INNER JOIN waste_bins w ON c.bin_id = w.bin_id
              WHERE w.status = 'ACTIVE'";
    
    $result = $conn->query($query);
    
    if (!$result) {
        echo "ERROR: Failed to fetch containers!\n";
        closeDBConnection($conn);
        exit(1);
    }
    
    $updatedCount = 0;
    $itemsInserted = 0;
    $alertsGenerated = 0;
    
    while ($container = $result->fetch_assoc()) {
        $containerId = $container['id'];
        $binId = $container['bin_id'];
        $containerType = $container['container_type'];
        $currentFill = (float)$container['fill_level_pct'];
        $currentWeight = (float)$container['weight_kg'];
        $maxCapacity = (float)$container['max_capacity_kg'];
        $currentParticles = (int)$container['particle_count'];
        
        // Determine fill rate based on container type
        $fillRate = GREEN_FILL_RATE;
        if ($containerType === 'YELLOW') {
            $fillRate = YELLOW_FILL_RATE;
        } elseif ($containerType === 'RED') {
            $fillRate = RED_FILL_RATE;
        }
        
        // Calculate new fill level (with some randomness)
        $newFill = $currentFill + $fillRate + (rand(-5, 5) / 10);
        
        // Reset if full (simulate emptying)
        if ($newFill >= 100) {
            $newFill = rand(5, 15); // Small amount after emptying
            echo "  └─ $binId/$containerType: Container was FULL, simulating emptying...\n";
        }
        
        // Ensure bounds
        $newFill = max(0, min(100, $newFill));
        
        // Calculate new weight (proportional to fill level)
        $newWeight = ($newFill / 100) * $maxCapacity;
        
        // Simulate particle count (air quality)
        // Higher fill = higher particle count
        $baseParticles = (int)($newFill * 8); // Scale with fill level
        $newParticles = $baseParticles + rand(-50, 50);
        $newParticles = max(0, $newParticles);
        
        // Determine status
        $status = getContainerStatus($newFill);
        
        // Update container
        $updateQuery = "UPDATE containers SET fill_level_pct = ?, weight_kg = ?, particle_count = ?, status = ?, last_updated = NOW() WHERE id = ?";
        $stmt = $conn->prepare($updateQuery);
        $stmt->bind_param('ddisi', $newFill, $newWeight, $newParticles, $status, $containerId);
        $stmt->execute();
        $stmt->close();
        
        $updatedCount++;
        
        // Update bin ping
        updateBinPing($conn, $binId);
        
        // Generate auto-alert if needed
        $beforeAlertCount = getAlertCount($conn);
        generateAutoAlert($conn, $binId, $containerId, $newFill, $containerType);
        $afterAlertCount = getAlertCount($conn);
        
        if ($afterAlertCount > $beforeAlertCount) {
            $alertsGenerated++;
            echo "  └─ $binId/$containerType: Alert generated (Fill: " . number_format($newFill, 1) . "%)\n";
        }
        
        // Randomly insert waste items (simulate sorting events)
        if (rand(1, 100) <= (WASTE_ITEM_PROBABILITY * 100)) {
            $inserted = insertRandomWasteItem($conn, $containerId, $containerType, $wasteItems, $containerCategories);
            if ($inserted) {
                $itemsInserted++;
            }
        }
        
        // echo "  $binId/$containerType: Fill " . number_format($newFill, 1) . "% | Weight " . number_format($newWeight, 2) . " kg | Particles $newParticles\n";
    }
    
    closeDBConnection($conn);
    
    $elapsedTime = time() - $startTime;
    
    echo "\n";
    echo "✓ Cycle completed in {$elapsedTime}s\n";
    echo "  - Containers updated: $updatedCount\n";
    echo "  - Waste items inserted: $itemsInserted\n";
    echo "  - Alerts generated: $alertsGenerated\n";
    echo "\n";
    
    if ($loopMode) {
        echo "Waiting " . UPDATE_INTERVAL . " seconds until next cycle...\n";
        echo "-------------------------------------------\n\n";
        sleep(UPDATE_INTERVAL);
    }
    
} while ($loopMode);

echo "Simulator stopped.\n";

/**
 * Insert random waste item
 */
function insertRandomWasteItem($conn, $containerId, $containerType, $wasteItems, $containerCategories) {
    global $wasteItems, $containerCategories;
    
    // Random item name
    $items = $wasteItems[$containerType];
    $itemName = $items[array_rand($items)];
    
    // Random category
    $categories = $containerCategories[$containerType];
    $category = $categories[array_rand($categories)];
    
    // Hazards probability based on container type
    $hazardOptions = ['LOW', 'MEDIUM', 'HIGH'];
    if ($containerType === 'GREEN') {
        $probabilities = [80, 15, 5]; // Mostly LOW
    } elseif ($containerType === 'YELLOW') {
        $probabilities = [60, 35, 5]; // Mostly LOW/MEDIUM
    } else { // RED
        $probabilities = [10, 30, 60]; // Mostly HIGH
    }
    
    $rand = rand(1, 100);
    if ($rand <= $probabilities[0]) {
        $hazard = 'LOW';
    } elseif ($rand <= $probabilities[0] + $probabilities[1]) {
        $hazard = 'MEDIUM';
    } else {
        $hazard = 'HIGH';
    }
    
    // Random confidence (0.75 - 0.99)
    $confidence = rand(75, 99) / 100;
    
    // Insert item
    $query = "INSERT INTO waste_items (container_id, item_name, category, hazards_probability, classification_confidence) VALUES (?, ?, ?, ?, ?)";
    $stmt = $conn->prepare($query);
    $stmt->bind_param('isssd', $containerId, $itemName, $category, $hazard, $confidence);
    $result = $stmt->execute();
    $stmt->close();
    
    return $result;
}

/**
 * Get alert count
 */
function getAlertCount($conn) {
    $query = "SELECT COUNT(*) as count FROM alerts";
    $result = $conn->query($query);
    $row = $result->fetch_assoc();
    return (int)$row['count'];
}
