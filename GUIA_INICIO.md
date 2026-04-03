# 🎨 Inventory Management App - Guía de Inicio Rápido

## ¡Bienvenido! 👋

Tu aplicación frontend de gestión de inventario está lista para usar. Aquí encontrarás todo lo que necesitas para comenzar.

## 🚀 ¿Cómo Ejecutar?

```bash
# 1. Asegúrate de estar en el directorio del proyecto
cd inventoryfront

# 2. Obtén las dependencias
flutter pub get

# 3. Ejecuta la app
flutter run

# O en Android Studio/VS Code
# Presiona F5 o usa Run > Run
```

## 📱 Flujo de la Aplicación

```
SplashScreen (3 segundos)
    ↓
LoginScreen (Ingresa cualquier usuario/contraseña)
    ↓
HomeScreen (Panel principal)
    ├─ Nuevo Resguardo
    ├─ Usuarios
    ├─ Resguardos
    ├─ Nuevo Usuario
    ├─ Inventario
    └─ Historial
```

## 🔑 Credenciales de Prueba

La app acepta cualquier usuario/contraseña en el login:
- **Usuario**: cualquier texto
- **Contraseña**: cualquier texto
- Solo requiere que ambos campos no estén vacíos

## 🎨 Contenido Personalizado

El proyecto está completamente **libre a tu creatividad**:

### 1. **Cambiar Colores Principales**
Edita `lib/themes/app_colors.dart`:
```dart
static const Color primaryBlue = Color(0xFF1E90FF);  // Cambia este color
static const Color primaryDark = Color(0xFF0055CC);
// etc...
```

### 2. **Modificar Animaciones**
En cualquier screen, puedes ajustar:
- `Duration` de animaciones
- Curvas (`Curves.easeInOut`, `Curves.elasticOut`, etc.)
- Valores de escala y desplazamiento

### 3. **Personalizar Texto**
Todos los textos están en español y son fácilmente editables en cada archivo.

### 4. **Agregar Nuevas Pantallas**
1. Crea un archivo en `lib/screens/`
2. Añade la ruta en `lib/routes/app_routes.dart`
3. Exporta desde `lib/screens/index.dart`

## 📦 Estructura de Carpetas - Resumen

| Carpeta | Propósito |
|---------|-----------|
| `screens/` | Todas las pantallas de la app |
| `widgets/` | Componentes reutilizables |
| `themes/` | Colores y estilos globales |
| `routes/` | Navegación y rutas |
| `models/` | Estructuras de datos (User, Item, etc) |
| `services/` | Lógica de negocio sin DB |
| `constants/` | Constantes globales |

## 🎭 Widgets Disponibles para Reutilizar

### `CustomButton`
```dart
CustomButton(
  label: 'Enviar',
  onPressed: () {},
  backgroundColor: AppColors.primaryBlue,
  icon: Icons.send,
  isLoading: false,
)
```

### `CustomTextField`
```dart
CustomTextField(
  label: 'Email',
  hint: 'correo@ejemplo.com',
  controller: _controller,
  prefixIcon: Icons.email,
  keyboardType: TextInputType.emailAddress,
)
```

### `AnimatedMenuItem`
```dart
AnimatedMenuItem(
  title: 'Opciones',
  subtitle: 'Descripción',
  icon: Icons.settings,
  iconColor: Colors.white,
  backgroundColor: Color(0xFF26C6DA),
  onTap: () {},
)
```

### `AnimatedBackground`
Envuelve cualquier widget:
```dart
AnimatedBackground(
  child: YourWidget(),
)
```

## 🔄 Próximos Pasos

### Integración con Backend
```dart
// Actualmente en lib/services/, conecta aquí:
Future<bool> login(String username, String password) async {
  // Reemplaza esto con tu API real
  final response = await http.post(
    Uri.parse('https://tu-api.com/login'),
    body: {'username': username, 'password': password},
  );
  return response.statusCode == 200;
}
```

### Base de Datos Local
Si necesitas persistencia:
```dart
// Opción 1: SharedPreferences (simple)
// Opción 2: Hive (recomendado)
// Opción 3: Sqflite (complejo)
```

## 🎯 Consejos de Desarrollo

1. **Hot Reload**: Presiona `r` en terminal para recargar cambios sin perder estado
2. **Hot Restart**: Presiona `R` para reiniciar completamente
3. **Debug**: Usa `flutter run -v` para más detalles
4. **Problemas**: Ejecuta `flutter clean` y luego `flutter pub get`

## 🐛 Troubleshooting

### Error: "Cannot find import"
```bash
flutter pub get
flutter clean
flutter pub get
```

### La app se ve rara en ciertos dispositivos
Verifica que uses `MediaQuery` para tamaños responsive.

### Animaciones lentas
Aumenta el `perfProfile` en terminal:
```bash
flutter run -v --profile
```

## 📚 Recursos Útiles

- **Icons**: [Material Icons](https://fonts.google.com/icons)
- **Colores**: Usa `AppColors` desde `lib/themes/app_colors.dart`
- **Curves**: [Flutter Curves](https://api.flutter.dev/flutter/animation/Curves-class.html)
- **Documentación**: [Flutter Docs](https://flutter.dev/docs)

## 💡 Ideas para Experimentar

1. **Agregar búsqueda**: Crea un campo en ReceiptsScreen para filtrar
2. **Gráficos**: Importa `charts_flutter` para visualizaciones
3. **Exportar PDF**: Integra `pdf` package
4. **Tema oscuro**: Usa `MediaQuery` para detectar preferencias del sistema
5. **Múltiples idiomas**: Implementa i18n/l10n

## 📞 Soporte

Si encuentras problemas:
1. Revisa los logs en terminal
2. Usa `flutter doctor` para diagnosticar
3. Limpia el proyecto: `flutter clean`
4. Reinstala dependencias: `flutter pub get`

---

**¡Ahora estás listo para desarrollar!** 🚀

Recuerda que esta es solo la estructura base. 
**¡Aplica tu creatividad y mejora la app!**

Versión: 1.0.0
Última actualización: Abril 2026
