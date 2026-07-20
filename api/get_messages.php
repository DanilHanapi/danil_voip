<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);
    echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    exit;
}

$userExtension = trim((string) ($_GET['userExtension'] ?? ''));
$contactExtension = trim((string) ($_GET['contactExtension'] ?? ''));

if ($userExtension === '') {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Missing userExtension']);
    exit;
}

$pdo = require_once __DIR__ . '/db.php';

if ($contactExtension !== '') {
    $stmt = $pdo->prepare(
        'SELECT * FROM messages WHERE (from_extension = ? AND to_extension = ?) OR (from_extension = ? AND to_extension = ?) ORDER BY created_at ASC'
    );
    $stmt->execute([$userExtension, $contactExtension, $contactExtension, $userExtension]);
} else {
    $stmt = $pdo->prepare(
        'SELECT * FROM messages WHERE from_extension = ? OR to_extension = ? ORDER BY created_at ASC'
    );
    $stmt->execute([$userExtension, $userExtension]);
}

$rows = $stmt->fetchAll();

foreach ($rows as $row) {
    $isIncoming = ($row['from_extension'] !== $userExtension);
    if ($isIncoming && (int) $row['is_read'] === 0) {
        $updateStmt = $pdo->prepare('UPDATE messages SET is_read = 1 WHERE id = ?');
        $updateStmt->execute([$row['id']]);
    }
}

$messages = array_map(function ($row) use ($userExtension) {
    $type = ($row['from_extension'] === $userExtension) ? 'outgoing' : 'incoming';
    return [
        'id' => $row['id'],
        'fromExtension' => $row['from_extension'],
        'toExtension' => $row['to_extension'],
        'text' => $row['text'],
        'timestamp' => $row['created_at'],
        'type' => $type,
        'isRead' => (bool) $row['is_read'],
        'status' => $row['status'],
    ];
}, $rows);

http_response_code(200);
echo json_encode(['success' => true, 'messages' => $messages]);
