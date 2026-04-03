# Inventory Management App - Frontend

Una elegante aplicación de gestión de inventario desarrollada en Flutter con una UI moderna, animaciones suaves y excelente experiencia de usuario.

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                 # Punto de entrada principal
├── constants/               # Constantes de la aplicación
│   └── app_constants.dart   # Constantes globales
├── models/                  # Modelos de datos
│   ├── user.dart           # Modelo de Usuario
│   ├── inventory_item.dart # Modelo de Artículo
│   └── index.dart          # Exportaciones
├── screens/                 # Pantallas principales (UI Pages)
│   ├── login_screen.dart       # Pantalla de login con animaciones
│   ├── home_screen.dart        # Pantalla principal con menú
│   ├── receipts_screen.dart    # Pantalla de resguardos
│   ├── inventory_screen.dart   # Pantalla de inventario
│   ├── users_screen.dart       # Pantalla de usuarios
│   ├── new_receipt_screen.dart # Formulario nuevo resguardo
│   ├── new_user_screen.dart    # Formulario nuevo usuario
│   ├── history_screen.dart     # Pantalla de historial
│   ├── settings_screen.dart    # Pantalla de configuración
│   └── index.dart              # Exportaciones
├── widgets/                 # Widgets reutilizables
│   ├── animated_background.dart     # Fondo animado elegante
│   ├── custom_button.dart          # Botón personalizado con animación
│   ├── custom_text_field.dart      # Campo de texto personalizado
│   ├── animated_menu_item.dart     # Tarjeta de menú con animación
│   └── index.dart                  # Exportaciones
├── routes/                  # Configuración de rutas
│   └── app_routes.dart      # Gestor de rutas y navegación
├── services/                # Servicios de negocio (sin BD)
│   ├── auth_service.dart       # Servicio de autenticación
│   ├── receipt_service.dart    # Servicio de resguardos
│   ├── inventory_service.dart  # Servicio de inventario
│   ├── user_service.dart       # Servicio de usuarios
│   └── index.dart              # Exportaciones
└── themes/                  # Temas y estilos
    ├── app_colors.dart      # Colores y gradientes
    └── app_theme.dart       # Tema general de la app
```

## 🎨 Características de Diseño

### Colores
- **Azul Principal**: `#1E90FF`
- **Azul Secundario**: `#00BCD4`
- **Naranja Acentuado**: `#FFB84D`
- Gradientes elegantes y modernos

### Animaciones
- ✨ **Fondo Animado**: Partículas flotantes suaves
- 🎯 **Botones**: Escala y presión visual
- 📱 **Tarjetas**: Deslizamientos y elevaciones
- 🔄 **Transiciones**: Suaves entre pantallas
- 🎪 **Logo**: Animación de entrada elástica

### Componentes
- Campo de texto con validación visual
- Botones con estados de carga
- Tarjetas de menú interactivas
- Drawer elegante con perfil de usuario
- Fondo degradado con movimiento

## 📱 Pantallas Principales

### 1. **LoginScreen** (`/login`)
- Inicio de sesión elegante
- Animación de logo y formulario
- Validación en tiempo real
- Fondo animado

### 2. **HomeScreen** (`/home`)
- Panel principal con bienvenida
- Información del usuario y fecha
- Grid de opciones principales (6 opciones)
- Drawer de navegación
- Fondo animado con partículas

### 3. **ReceiptsScreen** (`/receipts`)
- Lista de resguardos
- Estados: Completado/Pendiente
- Información de usuario y fecha
- FAB para crear nuevo resguardo

### 4. **InventoryScreen** (`/inventory`)
- Lista de artículos en inventario
- Estados: En Stock/Bajo Stock/Agotado
- Información de cantidad y categoría
- FAB para agregar artículo

### 5. **UsersScreen** (`/users`)
- Lista de usuarios del sistema
- Información: Nombre, Email, Rol, Estado
- Indicador de usuario activo/inactivo
- FAB para crear nuevo usuario

### 6. **NewReceiptScreen** (`/new_receipt`)
- Formulario para crear resguardo
- Campos: Usuario, Descripción
- Validación y submit

### 7. **NewUserScreen** (`/new_user`)
- Formulario para crear usuario
- Campos: Nombre, Email, Contraseña, Rol
- Selector de rol (dropdown)

### 8. **HistoryScreen** (`/history`)
- Historial de actividades
- Información: Acción, Usuario, Timestamp, Detalles

### 9. **SettingsScreen** (`/settings`)
- Configuración de cuenta
- Opciones de notificaciones
- Preferencias de apariencia
- Botón de cierre de sesión

## 🚀 Rutas Disponibles

```dart
/login              → Pantalla de inicio de sesión
/home               → Pantalla principal
/receipts           → Lista de resguardos
/inventory          → Lista de inventario
/users              → Lista de usuarios
/new_receipt        → Crear nuevo resguardo
/new_user           → Crear nuevo usuario
/history            → Historial de actividades
/settings           → Configuración
```

## 🎯 Servicios Disponibles

Todos los servicios están localizados en `lib/services/`:

### AuthService
- `login(username, password)` - Autenticación
- `logout()` - Cierre de sesión
- `isAuthenticated()` - Verificar estado
- `getCurrentUser()` - Obtener usuario actual

### ReceiptService
- `getReceipts()` - Obtener resguardos
- `createReceipt(receipt)` - Crear resguardo
- `updateReceipt(id, receipt)` - Actualizar
- `deleteReceipt(id)` - Eliminar

### InventoryService
- `getItems()` - Obtener artículos
- `addItem(item)` - Agregar artículo
- `updateQuantity(itemId, quantity)` - Actualizar cantidad
- `deleteItem(itemId)` - Eliminar artículo
- `searchItems(query)` - Buscar artículos

### UserService
- `getUsers()` - Obtener usuarios
- `createUser(user)` - Crear usuario
- `updateUser(userId, user)` - Actualizar usuario
- `deleteUser(userId)` - Eliminar usuario
- `getUserById(userId)` - Obtener usuario por ID

## 🎨 Temas

El archivo `lib/themes/app_theme.dart` contiene:
- **LightTheme**: Tema claro por defecto
- **DarkTheme**: Tema oscuro (disponible)

## 📦 Dependencias

Solo se utilizan dependencias base de Flutter:
- `flutter` (SDK)
- `cupertino_icons`

No hay dependencias externas ya que es solo frontend sin base de datos.

## ✨ Características Especiales

1. **Fondo Animado**: Utiliza trigonometría para crear un efecto de flotación suave
2. **Botones Dinámicos**: Reaccionan al toque con animaciones de escala
3. **Formularios Validados**: Campos con feedback visual
4. **Componentes Reutilizables**: Widgets modulares y componibles
5. **Diseño Responsivo**: Adaptable a diferentes tamaños de pantalla
6. **Experiencia Fluida**: Transiciones suaves entre pantallas

## 🚀 Próximas Mejoras

- [ ] Integración con backend/API
- [ ] Autenticación real con tokens
- [ ] Base de datos local (hive/sqflite)
- [ ] Funcionalidad de búsqueda avanzada
- [ ] Gráficos y reportes
- [ ] Notificaciones push
- [ ] Exportación de datos (PDF/Excel)
- [ ] Modo offline

## 📝 Notas de Desarrollo

- La app inicia en la pantalla de login (`/login`)
- Los datos son simulados (mock data) sin persistencia real
- Los servicios están preparados para integración futura con backend
- Todos los widgets tienen estado y animaciones para mejor UX
- El diseño sigue Material Design 3

---

**Versión**: 1.0.0  
**Última actualización**: Abril 2026
