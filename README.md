# Inventory Management — Flutter + GLPI

App Flutter de gestión de resguardos de activos TI integrada con [GLPI](https://glpi-project.org/) vía REST API.

## ¿Qué hace?

- Login con credenciales GLPI
- Ver y buscar activos de inventario (computadoras, monitores, impresoras, etc.)
- Crear **resguardos** de activos asignados a empleados
- Captura de **firma digital** en pantalla
- Generación de **PDF** del resguardo firmado
- Envío automático por **correo electrónico**
- Escaneo de **códigos QR** para seleccionar activos
- Modo **offline** con sincronización posterior
- Tema claro / oscuro

---

## Requisitos previos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.11+
- Un servidor **GLPI 10.x** con la Legacy REST API habilitada
- (Opcional) XAMPP con MariaDB 10.6+ para correr GLPI localmente

---

## Configuración del servidor GLPI

### 1. Instalar GLPI localmente (con XAMPP)

1. Instala [XAMPP](https://www.apachefriends.org) y arranca Apache + MySQL
2. Instala [MariaDB 10.11 LTS](https://mariadb.org/download/) en puerto `3307`
3. Descarga GLPI desde [glpi-project.org](https://glpi-project.org/downloads/) y extrae en `C:\xampp\htdocs\glpi`
4. Configura Apache para servir GLPI desde `/public` agregando en `httpd-vhosts.conf`:

```apache
Listen 8081

<VirtualHost *:8081>
    DocumentRoot "C:/xampp/htdocs/glpi/public"
    ServerName localhost
    SetEnv OPENSSL_CONF "C:/xampp/apache/conf/openssl.cnf"

    <Directory "C:/xampp/htdocs/glpi/public">
        Options FollowSymLinks
        AllowOverride All
        Require all granted
        RewriteEngine On
        RewriteCond %{REQUEST_FILENAME} !-f
        RewriteRule ^(.*)$ index.php [QSA,L]
    </Directory>
</VirtualHost>
```

5. Activa estas extensiones en `php.ini`:
   ```
   extension=gd
   extension=intl
   extension=zip
   extension=openssl
   extension=sodium
   ```

6. Abre `http://localhost:8081` e instala GLPI conectándolo a MariaDB en `localhost:3307`

### 2. Configurar la API en GLPI

1. **Configuración → General → API**
2. Activa **"Enable Legacy REST API"**
3. Agrega un **cliente API** → copia el **App Token**
4. Ve a tu perfil → **Preferencias → Passwords and access keys** → copia el **User Token**

---

## Configurar la app

Edita `lib/models/glpi_models.dart` y `lib/services/glpi_config.dart` con los datos de tu servidor:

```dart
// lib/models/glpi_models.dart
factory GlpiConfig.defaults() {
  return const GlpiConfig(
    serverUrl: 'http://TU_IP_O_DOMINIO/apirest.php',
    appToken: 'TU_APP_TOKEN',
    userToken: 'TU_USER_TOKEN',
    alias: 'Administrador GLPI',
    lastLoginName: 'glpi',
  );
}
```

```dart
// lib/services/glpi_config.dart
static const String defaultBaseUrl = 'http://TU_IP_O_DOMINIO/apirest.php';
static const String defaultAppToken = 'TU_APP_TOKEN';
static const String defaultUserToken = 'TU_USER_TOKEN';
```

> También puedes cambiar estos valores desde **Configuración → Servidor GLPI** dentro de la app sin tocar el código.

---

## Cómo ejecutar

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Correr en navegador (Chrome/Edge)
flutter run -d chrome

# 3. Correr en Windows Desktop
#    Requiere Visual Studio con workload "Desktop development with C++"
flutter run -d windows

# 4. Correr en Android
flutter run -d android
```

### Credenciales de acceso

| Usuario | Contraseña | Rol |
|---------|-----------|-----|
| `glpi` | `glpi` | Administrador |
| `pipe` | `pipelong` | Super-Admin bootstrap |
| `tech` | `tech` | Técnico |

> El usuario **`pipe`/`pipelong`** es un super-admin que la app crea automáticamente en GLPI al primer login.

---

## Estructura del proyecto

```
lib/
├── main.dart
├── models/          # Modelos de datos (GLPI + locales)
├── screens/         # Pantallas (prefijo glpi_ = integradas con API)
├── services/        # Servicios y repositorios GLPI
├── widgets/         # Componentes reutilizables
├── themes/          # Colores y tema Material Design 3
└── routes/          # Navegación
assets/
└── game/            # Easter egg 🎮
```

---

## Configuración SMTP (envío de correos)

Edita `lib/services/office_smtp_config.dart`:

```dart
const OfficeSmtpConfig({
  this.host = 'smtp.gmail.com',
  this.port = 587,
  this.username = 'tu_correo@gmail.com',
  this.password = 'tu_app_password',  // App Password de Google
  this.senderName = 'Resguardos TI',
});
```

Para Gmail necesitas una [App Password](https://myaccount.google.com/apppasswords) con verificación en dos pasos activada.

---

## Plataformas soportadas

| Plataforma | Estado |
|-----------|--------|
| Web (Chrome/Edge) | ✅ Funcional |
| Android | ✅ Funcional |
| Windows Desktop | ⚠️ Requiere VS C++ components |
| iOS / macOS | No probado |
