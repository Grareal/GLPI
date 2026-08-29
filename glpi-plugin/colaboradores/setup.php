<?php

use Glpi\Http\SessionManager;

define('PLUGIN_COLABORADORES_VERSION', '1.1.0');

function plugin_init_colaboradores(): void
{
    global $PLUGIN_HOOKS;

    $PLUGIN_HOOKS['csrf_compliant']['colaboradores'] = true;

    // Estos endpoints reciben el Session-Token de la REST API, no una cookie.
    SessionManager::registerPluginStatelessPath(
        'colaboradores',
        '#^/api/(?:empresas|colaboradores/[^/]+/[^/]+(?:/ensure-user)?|resguardos(?:/\d+)?|activos)$#'
    );
}

function plugin_version_colaboradores(): array
{
    return [
        'name'           => 'API de colaboradores',
        'version'        => PLUGIN_COLABORADORES_VERSION,
        'author'         => 'InventoryFront',
        'license'        => 'GPLv3+',
        'homepage'       => '',
        'requirements'   => [
            'glpi' => [
                'min' => '11.0.0',
                'max' => '11.0.99',
            ],
        ],
    ];
}

function plugin_colaboradores_check_prerequisites(): bool
{
    return version_compare(GLPI_VERSION, '11.0.0', '>=')
        && version_compare(GLPI_VERSION, '11.1.0', '<');
}

function plugin_colaboradores_check_config(bool $verbose = false): bool
{
    return true;
}
