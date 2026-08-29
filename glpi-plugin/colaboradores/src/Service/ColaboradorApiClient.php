<?php

namespace GlpiPlugin\Colaboradores\Service;

use JsonException;
use RuntimeException;

final class ColaboradorApiClient
{
    public function __construct(private readonly Configuration $configuration = new Configuration())
    {
    }

    /** @return array{status:int, data:mixed} */
    public function get(string $path): array
    {
        if (!function_exists('curl_init')) {
            throw new RuntimeException('La extension cURL de PHP no esta habilitada.');
        }

        $handle = curl_init($this->configuration->apiUrl() . $path);
        if ($handle === false) {
            throw new RuntimeException('No fue posible preparar la consulta de colaboradores.');
        }

        curl_setopt_array($handle, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_FOLLOWLOCATION => false,
            CURLOPT_CONNECTTIMEOUT => 5,
            CURLOPT_TIMEOUT => $this->configuration->timeoutSeconds(),
            CURLOPT_HTTPHEADER => [
                'Accept: application/json',
                'X-API-Key: ' . $this->configuration->apiKey(),
            ],
        ]);

        $body = curl_exec($handle);
        $status = (int) curl_getinfo($handle, CURLINFO_RESPONSE_CODE);
        $curlError = curl_error($handle);
        curl_close($handle);

        if ($body === false || $status === 0) {
            throw new RuntimeException('ApiColaborador no esta disponible. ' . $curlError);
        }

        try {
            $data = $body === '' ? null : json_decode($body, true, 512, JSON_THROW_ON_ERROR);
        } catch (JsonException $error) {
            throw new RuntimeException('ApiColaborador devolvio una respuesta invalida.', 0, $error);
        }

        return ['status' => $status, 'data' => $data];
    }
}
