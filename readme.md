Script de Automatización Basado en Memoria (Lua) ⚙️
Este repositorio contiene una herramienta de automatización avanzada desarrollada en Lua para entornos de emulación. El núcleo del proyecto se basa en la lectura y manipulación de punteros de memoria en tiempo real para optimizar procesos de búsqueda y filtrado de entidades bajo condiciones específicas.

🛠️ Stack Técnico
Lenguaje: Lua

Entorno: Emulación de sistemas embebidos (NDS)

Técnica: Memory Mapping & Pointer Offsetting

Lógica: State Machine (FSM)

📋 Características Técnicas
1. Gestión de Memoria Dinámica
El script utiliza una arquitectura de Offsets para localizar datos críticos en la RAM del sistema. Implementa funciones de actualización constante para rastrear punteros dinámicos que cambian según el estado del software base.

2. Algoritmo de Detección de Entidades
En lugar de depender de reconocimiento visual (OCR), el script accede directamente a los datos internos de las entidades generadas:

Filtrado de Atributos: Compara valores hexadecimales (PID/IVs) para identificar "objetivos de valor" antes de que el sistema los renderice visualmente.

Interrupción de Estados: Capacidad de detener la ejecución al cumplirse condiciones lógicas complejas, evitando falsos positivos.

3. Automatización de Movimiento y Control
Lógica de Posicionamiento: El script coordina coordenadas espaciales (X, Z) para ejecutar ciclos de movimiento optimizados.

Manejo de Interrupciones de Texto: Detecta señales de interrupción en la memoria para gestionar automáticamente diálogos o menús del sistema, asegurando una ejecución 24/7 sin bloqueos.