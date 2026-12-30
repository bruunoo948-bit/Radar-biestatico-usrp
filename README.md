# Radar-biestatico-usrp
# Radar Biestático Doppler con NI USRP-2901 (B210) y MATLAB

Proyecto de radar biestático de onda continua (tono complejo en +250 kHz) implementado en MATLAB con una **NI USRP-2901 / Ettus B210** (2 TX / 2 RX coherentes). Incluye scripts de prueba TX/RX, captura offline, cancelación de señal directa (RX1 − α·RX2) y visualización Doppler en tiempo real.

## Requisitos

- **Hardware:** NI USRP-2901 / Ettus B210 con dos antenas RX (vigilancia en RX1/RF0 y referencia en RX2/RF1) y una TX (TX1/RF0).
- **Software:** MATLAB con:
  - *Communications Toolbox* + *Communications Toolbox Support Package for USRP Radio*
  - *Signal Processing Toolbox*

## Estructura del proyecto

| Carpeta | Scripts | Descripción |
|---|---|---|
| `01_prueba_tx_rx/` | `trans_recep.m`, `transmitir_sdr.m`, `recibir_sdr.m` | Prueba TX/RX en tiempo real con espectro suavizado (fs = 2 MSps, fc = 600 MHz). |
| `02_captura/` | `recepcion.m` | Grabación de 5 s (2 TX / 2 RX) a 2 MSps en `captura_radar_5s.mat`. |
| `03_analisis_offline/` | `correlacion.m`, `diferencia_fase.m`, `potencia_fase_juntas.m`, `efecto_doppler.m`, `cancelancion_y_doppler.m`, `Resultado_total.m` | Correlaciones normalizadas, potencia y Δφ, cancelación de señal directa y espectrograma micro-Doppler. |
| `04_tiempo_real/` | `online.m` | Espectrograma Doppler en tiempo real con cancelación adaptativa suave (fs = 1 MSps, fc = 600 MHz). |

## Configuración rápida

1. Cambia el número de serie del USRP (`'30B56E4'`) en `recepcion.m`, `trans_recep.m` y `online.m` por el de tu dispositivo.
2. Ajusta `freq_portadora` / `fc` (por defecto `0.6e9` Hz) y las ganancias según tu banda y entorno.

## Flujo de uso

1. **Verificar enlace RF:** ejecuta `01_prueba_tx_rx/trans_recep.m`.
2. **Capturar señal (offline):** ejecuta `02_captura/recepcion.m` para generar `captura_radar_5s.mat` (no incluido en el repo por tamaño).
3. **Analizar la captura:** mueve el `.mat` a `03_analisis_offline/` (o usa `addpath`) y ejecuta `Resultado_total.m` o los scripts individuales.
4. **Modo en vivo:** ejecuta `04_tiempo_real/online.m`.
