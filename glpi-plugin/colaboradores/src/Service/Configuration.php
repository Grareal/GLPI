<?php

namespace GlpiPlugin\Colaboradores\Service;

use RuntimeException;

final class Configuration
{
    /** @var array<string, mixed> */
    private array $values;

    public function __construct()
    {
        $localFile = dirname(__DIR__, 2) . '/config.local.php';
        $local = is_file($localFile) ? require $localFile : [];
        if (!is_array($local)) {
            $local = [];
        }

        $this->values = [
            'api_url' => getenv('COLABORADORES_API_URL') ?: ($local['api_url'] ?? 'http://127.0.0.1:5080'),
            'api_key' => getenv('COLABORADORES_API_KEY') ?: ($local['api_key'] ?? ''),
            'timeout_seconds' => getenv('COLABORADORES_API_TIMEOUT') ?: ($local['timeout_seconds'] ?? 15),
            'allowed_origins' => $local['allowed_origins'] ?? ['*'],
        ];
    }

    public function apiUrl(): string
    {
        $url = rtrim(trim((string) $this->values['api_url']), '/');
        $parts = parse_url($url);
        if ($url === '' || !is_array($parts) || !in_array($parts['scheme'] ?? '', ['http', 'https'], true)) {
            throw new RuntimeException('La URL de ApiColaborador no es valida.');
        }
        return $url;
    }

    public function apiKey(): string
    {
        $key = trim((string) $this->values['api_key']);
        if ($key === '') {
            throw new RuntimeException('Falta configurar la llave de ApiColaborador en GLPI.');
        }
        return $key;
    }

    public function timeoutSeconds(): int
    {
        return max(2, min(60, (int) $this->values['timeout_seconds']));
    }

    /** @return string[] */
    public function allowedOrigins(): array
    {
        $origins = $this->values['allowed_origins'];
        if (is_string($origins)) {
            $origins = array_filter(array_map('trim', explode(',', $origins)));
        }
        return is_array($origins) ? array_values(array_map('strval', $origins)) : ['*'];
    }
}
