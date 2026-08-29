<?php

namespace GlpiPlugin\Colaboradores\Controller;

use Glpi\Controller\AbstractController;
use Glpi\Http\Firewall;
use Glpi\Security\Attribute\SecurityStrategy;
use GlpiPlugin\Colaboradores\Service\ColaboradorApiClient;
use GlpiPlugin\Colaboradores\Service\Configuration;
use GlpiPlugin\Colaboradores\Service\GlpiRestSessionAuthenticator;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\Routing\Attribute\Route;
use Throwable;

#[SecurityStrategy(Firewall::STRATEGY_NO_CHECK)]
final class ApiController extends AbstractController
{
    private const ASSET_TYPES = [
        'Computer', 'Monitor', 'Printer', 'NetworkEquipment', 'Peripheral',
        'Phone', 'Software', 'SoftwareLicense', 'Rack', 'PDU', 'Enclosure',
        'Datacenter', 'PassiveDCEquipment', 'Cable', 'Consumable', 'Cartridge',
    ];

    #[Route('api/activos', name: 'colaboradores_activos', methods: ['GET', 'OPTIONS'])]
    public function activos(Request $request): JsonResponse
    {
        if ($request->getMethod() === 'OPTIONS') {
            return $this->withCors($request, new JsonResponse(null, 204));
        }
        try {
            (new GlpiRestSessionAuthenticator())->authenticate($request);
        } catch (Throwable) {
            return $this->withCors($request, new JsonResponse(['error' => 'La sesion de GLPI no existe o expiro.'], 401));
        }

        $page = max(1, (int) $request->query->get('page', 1));
        $pageSize = min(100, max(10, (int) $request->query->get('pageSize', 50)));
        $search = trim((string) $request->query->get('search', ''));
        $itemType = trim((string) $request->query->get('itemType', ''));
        $stateId = max(0, (int) $request->query->get('stateId', 0));
        $locationId = max(0, (int) $request->query->get('locationId', 0));
        try {
            return $this->withCors($request, new JsonResponse($this->readAssetPage($page, $pageSize, $search, $itemType, $stateId, $locationId)));
        } catch (Throwable $error) {
            \Toolbox::logInFile('colaboradores', "operation=activos status=500 error={$error->getMessage()}\n");
            return $this->withCors($request, new JsonResponse(['error' => 'GLPI no pudo consultar los activos.'], 500));
        }
    }

    #[Route('api/resguardos', name: 'colaboradores_resguardos', methods: ['GET', 'OPTIONS'])]
    public function resguardos(Request $request): JsonResponse
    {
        if ($request->getMethod() === 'OPTIONS') {
            return $this->withCors($request, new JsonResponse(null, 204));
        }
        try {
            (new GlpiRestSessionAuthenticator())->authenticate($request);
        } catch (Throwable) {
            return $this->withCors($request, new JsonResponse(['error' => 'La sesion de GLPI no existe o expiro.'], 401));
        }

        $page = max(1, (int) $request->query->get('page', 1));
        $pageSize = min(100, max(10, (int) $request->query->get('pageSize', 25)));
        $search = trim((string) $request->query->get('search', ''));
        try {
            $result = $this->readReceiptPage($page, $pageSize, $search);
            return $this->withCors($request, new JsonResponse($result));
        } catch (Throwable $error) {
            \Toolbox::logInFile('colaboradores', "operation=resguardos status=500 error={$error->getMessage()}\n");
            return $this->withCors($request, new JsonResponse(['error' => 'GLPI no pudo consultar los resguardos.'], 500));
        }
    }

    #[Route('api/resguardos/{id}', name: 'colaboradores_resguardo', methods: ['GET', 'OPTIONS'], requirements: ['id' => '\\d+'])]
    public function resguardo(Request $request, int $id): JsonResponse
    {
        if ($request->getMethod() === 'OPTIONS') {
            return $this->withCors($request, new JsonResponse(null, 204));
        }
        try {
            (new GlpiRestSessionAuthenticator())->authenticate($request);
            $result = $this->readReceiptPage(1, 1, '', $id);
            if ($result['items'] === []) {
                return $this->withCors($request, new JsonResponse(['error' => 'Resguardo no encontrado.'], 404));
            }
            return $this->withCors($request, new JsonResponse($result['items'][0]));
        } catch (Throwable $error) {
            return $this->withCors($request, new JsonResponse(['error' => 'GLPI no pudo consultar el resguardo.'], 500));
        }
    }

    #[Route('api/empresas', name: 'colaboradores_empresas', methods: ['GET', 'OPTIONS'])]
    public function empresas(Request $request): JsonResponse
    {
        return $this->proxy($request, '/api/v1/empresas', 'empresas');
    }

    #[Route(
        'api/colaboradores/{empresa}/{empleado}',
        name: 'colaboradores_empleado',
        methods: ['GET', 'OPTIONS'],
        requirements: ['empresa' => '[A-Za-z0-9_-]{1,20}', 'empleado' => '[A-Za-z0-9_-]{1,30}']
    )]
    public function colaborador(Request $request, string $empresa, string $empleado): JsonResponse
    {
        $path = sprintf(
            '/api/v1/colaboradores/%s/%s',
            rawurlencode(strtoupper(trim($empresa))),
            rawurlencode(trim($empleado))
        );
        return $this->proxy($request, $path, "colaborador:$empresa/$empleado");
    }

    #[Route(
        'api/colaboradores/{empresa}/{empleado}/ensure-user',
        name: 'colaboradores_ensure_user',
        methods: ['POST', 'OPTIONS'],
        requirements: ['empresa' => '[A-Za-z0-9_-]{1,20}', 'empleado' => '[A-Za-z0-9_-]{1,30}']
    )]
    public function ensureUser(Request $request, string $empresa, string $empleado): JsonResponse
    {
        if ($request->getMethod() === 'OPTIONS') {
            return $this->withCors($request, new JsonResponse(null, 204));
        }

        try {
            $identity = (new GlpiRestSessionAuthenticator())->authenticate($request);
        } catch (Throwable) {
            return $this->withCors($request, new JsonResponse([
                'error' => 'La sesion de GLPI no existe o expiro.',
            ], 401));
        }

        $companyCode = strtoupper(trim($empresa));
        $employeeCode = trim($empleado);
        $path = sprintf(
            '/api/v1/colaboradores/%s/%s',
            rawurlencode($companyCode),
            rawurlencode($employeeCode)
        );

        try {
            $upstream = (new ColaboradorApiClient())->get($path);
            if ($upstream['status'] === 404) {
                return $this->withCors($request, new JsonResponse([
                    'error' => 'El colaborador no existe en la empresa indicada.',
                ], 404));
            }
            if ($upstream['status'] < 200 || $upstream['status'] >= 300 || !is_array($upstream['data'])) {
                return $this->withCors($request, new JsonResponse([
                    'error' => 'ApiColaborador no pudo validar al colaborador.',
                ], 502));
            }

            $result = $this->ensureCatalogUser($companyCode, $employeeCode, $upstream['data']);
            \Toolbox::logInFile(
                'colaboradores',
                sprintf(
                    "user=%d operation=ensure-user:%s/%s glpi_user=%d created=%s status=200\n",
                    $identity['id'],
                    $companyCode,
                    $employeeCode,
                    $result['glpiUserId'],
                    $result['created'] ? 'yes' : 'no'
                )
            );
            return $this->withCors($request, new JsonResponse($result));
        } catch (Throwable $error) {
            \Toolbox::logInFile(
                'colaboradores',
                sprintf(
                    "user=%d operation=ensure-user:%s/%s status=500 error=%s\n",
                    $identity['id'],
                    $companyCode,
                    $employeeCode,
                    $error->getMessage()
                )
            );
            return $this->withCors($request, new JsonResponse([
                'error' => 'GLPI no pudo crear el usuario de catalogo.',
            ], 500));
        }
    }

    /**
     * @param array<string, mixed> $employee
     * @return array{glpiUserId:int, login:string, displayName:string, created:bool}
     */
    private function ensureCatalogUser(string $companyCode, string $employeeCode, array $employee): array
    {
        $safeCompany = strtolower((string) preg_replace('/[^a-z0-9]+/i', '_', $companyCode));
        $safeEmployee = strtolower((string) preg_replace('/[^a-z0-9]+/i', '_', $employeeCode));
        $login = trim("colab_{$safeCompany}_{$safeEmployee}", '_');
        $fullName = trim((string) ($employee['nombre'] ?? ''));
        if ($login === '' || $fullName === '') {
            throw new \RuntimeException('ApiColaborador devolvio datos incompletos.');
        }

        $user = new \User();
        if ($user->getFromDBByCrit(['name' => $login, 'is_deleted' => 0])) {
            return [
                'glpiUserId' => (int) $user->getID(),
                'login' => $login,
                'displayName' => $fullName,
                'created' => false,
            ];
        }

        $details = [
            'Usuario de catalogo creado automaticamente desde ApiColaborador.',
            "Empresa: $companyCode",
            "Clave empleado: $employeeCode",
        ];
        foreach ([
            'puesto' => 'Puesto',
            'departamento' => 'Departamento',
            'division' => 'Division',
            'centroCosto' => 'Centro de costo',
        ] as $field => $label) {
            $value = trim((string) ($employee[$field] ?? ''));
            if ($value !== '') {
                $details[] = "$label: $value";
            }
        }
        $details[] = 'Sin contrasena y sin perfil de acceso.';

        $id = $user->add([
            'name' => $login,
            'firstname' => $fullName,
            'realname' => '',
            'registration_number' => "$companyCode-$employeeCode",
            'comment' => implode("\n", $details),
            'is_active' => 1,
            'authtype' => \Auth::NOT_YET_AUTHENTIFIED,
            'auths_id' => 0,
            'profiles_id' => 0,
            'entities_id' => (int) ($_SESSION['glpiactive_entity'] ?? 0),
        ]);
        if (!$id) {
            // Puede existir por una peticion concurrente.
            $concurrent = new \User();
            if ($concurrent->getFromDBByCrit(['name' => $login, 'is_deleted' => 0])) {
                $id = (int) $concurrent->getID();
                return [
                    'glpiUserId' => $id,
                    'login' => $login,
                    'displayName' => $fullName,
                    'created' => false,
                ];
            }
            throw new \RuntimeException('User::add no devolvio un identificador.');
        }

        return [
            'glpiUserId' => (int) $id,
            'login' => $login,
            'displayName' => $fullName,
            'created' => true,
        ];
    }

    /** @return array{items:array<int,array<string,mixed>>,page:int,pageSize:int,total:int,hasMore:bool} */
    private function readReceiptPage(int $page, int $pageSize, string $search, ?int $ticketId = null): array
    {
        global $DB;

        $entityIds = array_map('intval', (array) ($_SESSION['glpiactiveentities'] ?? [$_SESSION['glpiactive_entity'] ?? 0]));
        $receiptCondition = [
            'OR' => [
                'name' => ['LIKE', 'RES-%'],
                'content' => ['LIKE', '%[RESGUARDO]%'],
            ],
            'is_deleted' => 0,
            'entities_id' => $entityIds,
        ];
        if ($ticketId !== null) {
            $receiptCondition['id'] = $ticketId;
        }
        if ($search !== '') {
            $needle = '%' . $search . '%';
            $receiptCondition[] = ['OR' => ['name' => ['LIKE', $needle], 'content' => ['LIKE', $needle]]];
        }

        $total = count($DB->request(['FROM' => 'glpi_tickets', 'WHERE' => $receiptCondition]));
        $iterator = $DB->request([
            'SELECT' => ['id', 'name', 'content', 'status', 'priority', 'urgency', 'impact', 'entities_id', 'date', 'date_creation'],
            'FROM' => 'glpi_tickets',
            'WHERE' => $receiptCondition,
            'ORDER' => ['id DESC'],
            'START' => ($page - 1) * $pageSize,
            'LIMIT' => $pageSize,
        ]);
        $tickets = [];
        foreach ($iterator as $row) {
            $row['id'] = (int) $row['id'];
            $tickets[$row['id']] = $row;
        }
        if ($tickets === []) {
            return ['items' => [], 'page' => $page, 'pageSize' => $pageSize, 'total' => $total, 'hasMore' => false];
        }

        $ticketIds = array_keys($tickets);
        $requesterIds = [];
        foreach ($DB->request(['FROM' => 'glpi_tickets_users', 'WHERE' => ['tickets_id' => $ticketIds, 'type' => 1]]) as $link) {
            $requesterIds[(int) $link['tickets_id']] = (int) $link['users_id'];
        }
        $users = [];
        if ($requesterIds !== []) {
            foreach ($DB->request(['SELECT' => ['id', 'name', 'firstname', 'realname'], 'FROM' => 'glpi_users', 'WHERE' => ['id' => array_values($requesterIds)]]) as $user) {
                $display = trim(implode(' ', array_filter([(string) $user['firstname'], (string) $user['realname']])));
                $users[(int) $user['id']] = $display !== '' ? $display : (string) $user['name'];
            }
        }

        $itemLinks = [];
        $idsByType = [];
        foreach ($DB->request(['FROM' => 'glpi_items_tickets', 'WHERE' => ['tickets_id' => $ticketIds]]) as $link) {
            $type = (string) $link['itemtype'];
            $assetId = (int) $link['items_id'];
            $itemLinks[] = ['id' => (int) $link['id'], 'tickets_id' => (int) $link['tickets_id'], 'itemtype' => $type, 'items_id' => $assetId];
            if (class_exists($type) && is_a($type, \CommonDBTM::class, true)) {
                $idsByType[$type][] = $assetId;
            }
        }
        $assetDetails = [];
        foreach ($idsByType as $type => $ids) {
            $table = getTableForItemType($type);
            $fields = ['id'];
            foreach (['name', 'serial', 'otherserial'] as $field) {
                if ($DB->fieldExists($table, $field)) {
                    $fields[] = $field;
                }
            }
            foreach ($DB->request(['SELECT' => $fields, 'FROM' => $table, 'WHERE' => ['id' => array_values(array_unique($ids))]]) as $asset) {
                $assetDetails[$type][(int) $asset['id']] = $asset;
            }
        }
        $assetsByTicket = array_fill_keys($ticketIds, []);
        foreach ($itemLinks as $link) {
            $type = $link['itemtype'];
            $assetId = $link['items_id'];
            $asset = $assetDetails[$type][$assetId] ?? [];
            $assetsByTicket[$link['tickets_id']][] = [
                'linkId' => $link['id'], 'assetId' => $assetId, 'itemType' => $type,
                'name' => (string) ($asset['name'] ?? $assetId),
                'serial' => (string) ($asset['serial'] ?? ''),
                'inventoryNumber' => (string) ($asset['otherserial'] ?? ''),
            ];
        }

        $items = [];
        foreach ($tickets as $id => $ticket) {
            $requesterId = $requesterIds[$id] ?? null;
            $items[] = [
                'id' => $id, 'name' => (string) $ticket['name'], 'content' => (string) $ticket['content'],
                'status' => (int) $ticket['status'], 'priority' => (int) $ticket['priority'],
                'urgency' => (int) $ticket['urgency'], 'impact' => (int) $ticket['impact'],
                'entities_id' => (int) $ticket['entities_id'], 'date' => (string) ($ticket['date'] ?: $ticket['date_creation']),
                'requesterId' => $requesterId, 'requester' => $requesterId === null ? '' : ($users[$requesterId] ?? (string) $requesterId),
                'assetLinks' => $assetsByTicket[$id] ?? [],
            ];
        }
        return ['items' => $items, 'page' => $page, 'pageSize' => $pageSize, 'total' => $total, 'hasMore' => $page * $pageSize < $total];
    }

    /** @return array{items:array<int,array<string,mixed>>,types:array<int,string>,page:int,pageSize:int,total:int,hasMore:bool} */
    private function readAssetPage(int $page, int $pageSize, string $search, string $requestedType, int $stateId, int $locationId): array
    {
        global $DB;

        $entityIds = array_map('intval', (array) ($_SESSION['glpiactiveentities'] ?? [$_SESSION['glpiactive_entity'] ?? 0]));
        $availableTypes = [];
        foreach (self::ASSET_TYPES as $type) {
            if (!class_exists($type) || !is_a($type, \CommonDBTM::class, true)) {
                continue;
            }
            if (method_exists($type, 'canView') && !$type::canView()) {
                continue;
            }
            $availableTypes[] = $type;
        }
        $types = $requestedType === ''
            ? $availableTypes
            : array_values(array_filter($availableTypes, static fn(string $type): bool => $type === $requestedType));

        $offset = ($page - 1) * $pageSize;
        $remaining = $pageSize;
        $total = 0;
        $items = [];
        $matchingUserIds = [];
        if ($search !== '') {
            $needle = '%' . $search . '%';
            foreach ($DB->request(['SELECT' => ['id'], 'FROM' => 'glpi_users', 'WHERE' => ['is_deleted' => 0, 'OR' => ['name' => ['LIKE', $needle], 'firstname' => ['LIKE', $needle], 'realname' => ['LIKE', $needle]]]]) as $user) {
                $matchingUserIds[] = (int) $user['id'];
            }
        }
        foreach ($types as $type) {
            $table = getTableForItemType($type);
            $conditions = [];
            if ($DB->fieldExists($table, 'is_deleted')) {
                $conditions['is_deleted'] = 0;
            }
            if ($DB->fieldExists($table, 'entities_id')) {
                $conditions['entities_id'] = $entityIds;
            }
            if ($stateId > 0) {
                $conditions[$DB->fieldExists($table, 'states_id') ? 'states_id' : 'id'] = $DB->fieldExists($table, 'states_id') ? $stateId : 0;
            }
            if ($locationId > 0) {
                $conditions[$DB->fieldExists($table, 'locations_id') ? 'locations_id' : 'id'] = $DB->fieldExists($table, 'locations_id') ? $locationId : 0;
            }
            if ($search !== '') {
                $searchable = [];
                foreach (['name', 'serial', 'otherserial', 'comment'] as $field) {
                    if ($DB->fieldExists($table, $field)) {
                        $searchable[$field] = ['LIKE', '%' . $search . '%'];
                    }
                }
                if ($matchingUserIds !== [] && $DB->fieldExists($table, 'users_id')) {
                    $searchable['users_id'] = $matchingUserIds;
                }
                if ($searchable !== []) {
                    $conditions[] = ['OR' => $searchable];
                }
            }
            $typeCount = count($DB->request(['FROM' => $table, 'WHERE' => $conditions]));
            $total += $typeCount;
            if ($remaining <= 0 || $offset >= $typeCount) {
                $offset = max(0, $offset - $typeCount);
                continue;
            }

            $fields = ['id'];
            foreach (['name', 'serial', 'otherserial', 'comment', 'users_id', 'locations_id', 'states_id', 'entities_id'] as $field) {
                if ($DB->fieldExists($table, $field)) {
                    $fields[] = $field;
                }
            }
            $iterator = $DB->request([
                'SELECT' => $fields, 'FROM' => $table, 'WHERE' => $conditions,
                'ORDER' => $DB->fieldExists($table, 'name') ? ['name ASC', 'id ASC'] : ['id ASC'],
                'START' => $offset, 'LIMIT' => $remaining,
            ]);
            foreach ($iterator as $row) {
                $row['_appItemType'] = $type;
                $items[] = $row;
            }
            $remaining -= count($iterator);
            $offset = 0;
        }

        $this->expandAssetDropdowns($items, 'users_id', 'glpi_users', static function (array $row): string {
            $display = trim(implode(' ', array_filter([(string) ($row['firstname'] ?? ''), (string) ($row['realname'] ?? '')])));
            return $display !== '' ? $display : (string) ($row['name'] ?? '');
        });
        $this->expandAssetDropdowns($items, 'locations_id', 'glpi_locations', static fn(array $row): string => (string) ($row['completename'] ?? $row['name'] ?? ''));
        $this->expandAssetDropdowns($items, 'states_id', 'glpi_states', static fn(array $row): string => (string) ($row['completename'] ?? $row['name'] ?? ''));

        return ['items' => $items, 'types' => $availableTypes, 'page' => $page, 'pageSize' => $pageSize, 'total' => $total, 'hasMore' => $page * $pageSize < $total];
    }

    /** @param array<int,array<string,mixed>> $items */
    private function expandAssetDropdowns(array &$items, string $field, string $table, callable $label): void
    {
        global $DB;
        $ids = array_values(array_unique(array_filter(array_map(static fn(array $item): int => (int) ($item[$field] ?? 0), $items))));
        if ($ids === []) {
            return;
        }
        $labels = [];
        foreach ($DB->request(['FROM' => $table, 'WHERE' => ['id' => $ids]]) as $row) {
            $labels[(int) $row['id']] = $label($row);
        }
        foreach ($items as &$item) {
            $id = (int) ($item[$field] ?? 0);
            if ($id > 0 && isset($labels[$id])) {
                $item[$field . '_dropdown'] = $labels[$id];
            }
        }
        unset($item);
    }

    private function proxy(Request $request, string $path, string $operation): JsonResponse
    {
        if ($request->getMethod() === 'OPTIONS') {
            return $this->withCors($request, new JsonResponse(null, 204));
        }

        try {
            $identity = (new GlpiRestSessionAuthenticator())->authenticate($request);
        } catch (Throwable) {
            return $this->withCors($request, new JsonResponse([
                'error' => 'La sesion de GLPI no existe o expiro.',
            ], 401));
        }

        try {
            $upstream = (new ColaboradorApiClient())->get($path);
            $status = $upstream['status'];
            if ($status === 401 || $status === 403) {
                $status = 502;
                $upstream['data'] = ['error' => 'GLPI no pudo autenticarse con ApiColaborador.'];
            } elseif ($status < 200 || $status >= 300) {
                $status = $status === 404 ? 404 : 502;
                if ($status === 502) {
                    $upstream['data'] = ['error' => 'ApiColaborador no pudo completar la consulta.'];
                }
            }

            \Toolbox::logInFile(
                'colaboradores',
                sprintf("user=%d operation=%s status=%d\n", $identity['id'], $operation, $status)
            );
            return $this->withCors($request, new JsonResponse($upstream['data'], $status));
        } catch (Throwable $error) {
            \Toolbox::logInFile(
                'colaboradores',
                sprintf("user=%d operation=%s status=503 error=%s\n", $identity['id'], $operation, $error->getMessage())
            );
            return $this->withCors($request, new JsonResponse([
                'error' => 'El servicio de colaboradores no esta disponible.',
            ], 503));
        }
    }

    private function withCors(Request $request, JsonResponse $response): JsonResponse
    {
        $origin = (string) $request->headers->get('Origin', '');
        $allowed = (new Configuration())->allowedOrigins();
        if (in_array('*', $allowed, true)) {
            $response->headers->set('Access-Control-Allow-Origin', '*');
        } elseif ($origin !== '' && in_array($origin, $allowed, true)) {
            $response->headers->set('Access-Control-Allow-Origin', $origin);
            $response->headers->set('Vary', 'Origin');
        }
        $response->headers->set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
        $response->headers->set('Access-Control-Allow-Headers', 'Accept, Content-Type, App-Token, Session-Token');
        $response->headers->set('Cache-Control', 'no-store');
        return $response;
    }
}
