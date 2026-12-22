# Espadas

Juego 2D de duelos de espadas por rondas desarrollado en **Godot 4.7** con GDScript. En cada ronda, los *minions* aliados y enemigos se mueven de forma autónoma usando dirección contextual (*Context Steering*) y *dash* para esquivar peligros y paredes, mientras las espadas se enfrentan en la arena. Al ganar una ronda puedes elegir una mejora para la siguiente, y el enemigo recibe una mejora aleatoria.

## Características

- **Combate por rondas**: al derrotar al *minion* enemigo avanzas de ronda y eliges 1 de 3 mejoras aleatorias; al perder se reinicia la partida y vuelves al menú principal.
- **Sistema de mejoras (`DatosJuego` autoload)**:
  - `Fuerza +` (+10 daño)
  - `Vida +` (+50 HP máximo)
  - `Tamaño -` (-15% tamaño del *minion*)
  - `Tamaño +` (+15% tamaño del arma)
  - `Tamaño -` (-15% tamaño del arma)
- **IA con Context Steering y evasión de paredes**: tanto el *minion* aliado (`vida_aliado.gd`) como el enemigo (`vida.gd`) utilizan un radar de 16 rayos para detectar muros, pasear, huir de amenazas y ejecutar un *dash* con *cooldown*.
- **Cámara de seguimiento y minicámara**: `SubViewport` conectado al mundo 2D principal para seguir al *minion* del jugador en tiempo real.
- **Interfaz básica**: menú principal (`Jugar`, `Opciones`, `Salir`), menú de opciones y pantalla de selección de mejoras con pausa.

## Requisitos

- **Godot Engine 4.7** o superior (probado en `4.7.2-stable`, renderizador `mobile`, resolución base `1920x1080`).

## Cómo ejecutar

1. Clona o descarga este repositorio.
2. Abre **Godot Engine 4.7+**.
3. Haz clic en **Import** y selecciona el archivo `project.godot` de la raíz del proyecto.
4. Presiona **F5** (o el botón *Play*) para iniciar desde el menú principal.

## Estructura principal del proyecto

```text
espadas/
├── project.godot
├── .gitignore
├── .gitattributes
├── scenas/
│   ├── scena.tscn              # Arena principal de combate
│   ├── mejoras.tscn            # Pantalla de selección de mejoras
│   ├── opciones.tscn           # Menú de opciones
│   └── camera_2d_player.gd     # Cámara de seguimiento
└── scripts/
    ├── DatosJuego.gd           # Autoload con el estado de rondas y mejoras
    ├── menu_principal.gd       # Lógica del menú principal
    ├── menu_opciones.gd        # Lógica del menú de opciones
    ├── scena.gd                # Flujo de la arena, minicámara y fin de ronda
    ├── mejoras.gd              # Pool y aplicación de mejoras
    ├── vida_aliado.gd          # Vida, radar (16 rayos) y dash del minion aliado
    └── vida.gd                 # Vida, radar (16 rayos) y dash del minion enemigo
```

## Subir a Git

El archivo `.gitignore` ya está configurado para **Godot 4+** (ignora `.godot/`, `/android/`, *builds*/exportaciones, archivos temporales del sistema operativo y carpetas de IDE).

```bash
git init
git add .
git commit -m "Commit inicial del proyecto Espadas"
```

> **Nota:** No ignores los archivos `*.import` ni `*.uid`, ya que Godot 4 los necesita para mantener las referencias entre escenas y recursos.
