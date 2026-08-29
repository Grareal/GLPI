<?php

namespace GlpiPlugin\Colaboradores\Service;

use GLPIKey;
use RuntimeException;
use Session;
use Symfony\Component\HttpFoundation\Request;
use Throwable;

final class GlpiRestSessionAuthenticator
{
    /** @return array{id:int, name:string} */
    public function authenticate(Request $request): array
    {
        $token = trim((string) $request->headers->get('Session-Token', ''));
        if ($token === '') {
            throw new RuntimeException('Falta el Session-Token de GLPI.');
        }

        try {
            $decoded = base64_decode($token, true);
            if ($decoded === false) {
                throw new RuntimeException('Session-Token invalido.');
            }
            $sessionId = trim((string) (new GLPIKey())->decrypt($decoded));
        } catch (Throwable $error) {
            throw new RuntimeException('Session-Token invalido.', 0, $error);
        }

        if ($sessionId === '' || !preg_match('/^[A-Za-z0-9,-]+$/', $sessionId)) {
            throw new RuntimeException('Session-Token invalido.');
        }

        if (session_status() === PHP_SESSION_ACTIVE && session_id() !== $sessionId) {
            session_write_close();
        }
        if (session_status() !== PHP_SESSION_ACTIVE) {
            session_id($sessionId);
            Session::start();
            Session::loadLanguage();
        }

        $validId = (string) ($_SESSION['valid_id'] ?? '');
        $userId = (int) ($_SESSION['glpiID'] ?? 0);
        if ($userId <= 0 || ($validId !== '' && !hash_equals($validId, $sessionId))) {
            if (session_status() === PHP_SESSION_ACTIVE) {
                session_write_close();
            }
            throw new RuntimeException('La sesion de GLPI no existe o expiro.');
        }

        $identity = [
            'id' => $userId,
            'name' => (string) ($_SESSION['glpiname'] ?? $userId),
        ];

        // El proxy solo lee datos; liberamos el bloqueo de la sesion enseguida.
        session_write_close();
        return $identity;
    }
}
