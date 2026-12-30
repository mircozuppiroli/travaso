<?php
declare(strict_types=1);

const MAX_CORPO = 8192;
const MAX_IN_ATTESA = 3000;

function rispondi(int $stato): void
{
    http_response_code($stato);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo $stato === 200 ? '{"ricevuto":true}' : '{"ricevuto":false}';
    exit;
}

function haChiavi(array $dati, array $chiavi): bool
{
    return count($dati) === count($chiavi) &&
        count(array_diff($chiavi, array_keys($dati))) === 0;
}

function rispetta($valore, string $modello): bool
{
    return is_string($valore) && preg_match($modello, $valore) === 1;
}

function valida(array $dati): bool
{
    $rimedi = [
        'finestra-a-parte', 'dxvk', 'vulkan', 'senza-scheda-video',
        'audio-alsa', 'audio-pulse', 'windows-7', 'audio-giochi', 'lettori-video',
        'caratteri-semplici', 'caratteri-windows', 'caselle-di-testo', 'disegno-scritte',
        'wine-nuovo', 'proton', 'mfc42', 'vb6run', 'dotnet48', 'vcrun2013',
        'vcrun2022', 'msxml3', 'msxml6', 'd3dcompiler_47', 'comctl32', 'xmllite',
        'mspatcha',
    ];
    if (!haChiavi($dati, ['formato', 'invio', 'travaso', 'sistema', 'exe', 'sintomo', 'esiti']) ||
        $dati['formato'] !== 1 ||
        !rispetta($dati['invio'], '~\A[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}\z~') ||
        !rispetta($dati['travaso'], '~\A[0-9]{1,5}(?:\.[0-9]{1,5}){3}\z~') ||
        !in_array($dati['sistema'], ['linux', 'macos'], true) ||
        !rispetta($dati['exe'], "~\A[A-Za-z0-9][A-Za-z0-9 ._+()'-]{0,95}\.exe\z~i") ||
        !in_array($dati['sintomo'], ['nero', 'muto', 'caratteri', 'lento', 'altro'], true) ||
        !is_array($dati['esiti']) || !array_is_list($dati['esiti']) ||
        count($dati['esiti']) < 1 || count($dati['esiti']) > 30) {
        return false;
    }

    foreach ($dati['esiti'] as $esito) {
        if (!is_array($esito) || !haChiavi($esito, ['rimedio', 'wine', 'scheda', 'funziona']) ||
            !in_array($esito['rimedio'], $rimedi, true) ||
            !rispetta($esito['wine'], '~\A[A-Za-z0-9.-]{0,40}\z~') ||
            !in_array($esito['scheda'], ['', 'amd', 'nvidia', 'intel'], true) ||
            !is_bool($esito['funziona'])) {
            return false;
        }
    }
    return true;
}

function salva(string $cartella, array $dati): int
{
    $blocco = @fopen($cartella . '/.ricezione.lock', 'c');
    if ($blocco === false) {
        return 503;
    }
    try {
        if (!flock($blocco, LOCK_EX)) {
            return 503;
        }

        $file = $cartella . '/' . $dati['invio'] . '.json';
        $contenuto = json_encode($dati, JSON_THROW_ON_ERROR) . "\n";
        if (is_file($file)) {
            $precedente = @file_get_contents($file, false, null, 0, MAX_CORPO + 1);
            return $precedente === $contenuto ? 200 : 409;
        }

        $inAttesa = glob($cartella . '/*.json', GLOB_NOSORT);
        if ($inAttesa === false || count($inAttesa) >= MAX_IN_ATTESA) {
            return 503;
        }

        $temporaneo = @tempnam($cartella, '.esito-');
        if ($temporaneo === false) {
            return 503;
        }
        try {
            if (dirname($temporaneo) !== $cartella ||
                @file_put_contents($temporaneo, $contenuto) !== strlen($contenuto) ||
                !@rename($temporaneo, $file)) {
                return 503;
            }
        } finally {
            if (is_file($temporaneo)) {
                @unlink($temporaneo);
            }
        }
        return 200;
    } finally {
        fclose($blocco);
    }
}

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST');
    rispondi(405);
}

$tipo = strtolower(trim(explode(';', $_SERVER['CONTENT_TYPE'] ?? '')[0]));
if ($tipo !== 'application/json') {
    rispondi(415);
}

$corpo = file_get_contents('php://input', false, null, 0, MAX_CORPO + 1);
if ($corpo === false || strlen($corpo) > MAX_CORPO) {
    rispondi(413);
}
$dati = json_decode($corpo, true, 8);
if (!is_array($dati) || !valida($dati)) {
    rispondi(400);
}

$percorso = getenv('TRAVASO_ESITI_DIR');
$radiceWeb = $_SERVER['DOCUMENT_ROOT'] ?? '';
if (!is_string($percorso) || !str_starts_with($percorso, DIRECTORY_SEPARATOR) || $radiceWeb === '') {
    rispondi(503);
}
$cartella = realpath($percorso);
$documentRoot = realpath($radiceWeb);
if ($cartella === false || $documentRoot === false || !is_dir($cartella) ||
    !is_writable($cartella) || $cartella === $documentRoot ||
    str_starts_with($cartella, rtrim($documentRoot, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR)) {
    rispondi(503);
}
rispondi(salva($cartella, $dati));
