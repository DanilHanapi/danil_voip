<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    exit;
}

$input = file_get_contents('php://input');
if (empty($input)) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Empty request body']);
    exit;
}

$data = json_decode($input, true);
if (!is_array($data)) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Invalid JSON']);
    exit;
}

$fromExtension = trim((string) ($data['fromExtension'] ?? ''));
$toExtension = trim((string) ($data['toExtension'] ?? ''));
$text = trim((string) ($data['text'] ?? ''));
$timestamp = $data['timestamp'] ?? date('c');

if ($fromExtension === '' || $toExtension === '' || $text === '') {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Missing required fields']);
    exit;
}

$pdo = require_once __DIR__ . '/db.php';

$id = uniqid('msg_', true);
$stmt = $pdo->prepare(
    'INSERT INTO messages (id, from_extension, to_extension, text, created_at, type, is_read, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
);

$stmt->execute([
    $id,
    $fromExtension,
    $toExtension,
    $text,
    $timestamp,
    'outgoing',
    1,
    'sent',
]);

$message = [
    'id' => $id,
    'fromExtension' => $fromExtension,
    'toExtension' => $toExtension,
    'text' => $text,
    'timestamp' => $timestamp,
    'type' => 'outgoing',
    'isRead' => true,
    'status' => 'sent',
];

http_response_code(200);
echo json_encode(['success' => true, 'message' => $message]);
