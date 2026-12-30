clear; clc; close all;

%% 1. Parámetros de configuración
serial_usrp    = '30B56E4';   % NI USRP-2901 (B210)
freq_portadora = 0.6e9;      % 4.83 GHz
fs             = 2e6;         % 2 MSps
master_clock   = 16e6;        % 16 MHz
freq_tono      = 250e3;       % Tono a +250 kHz (4.830250 GHz)
muestras_frame = 4096;

%% 2. Inicializar Transmisor (RF0 -> TX1/RX1)
tx = comm.SDRuTransmitter(...
    'Platform', 'B210', ...
    'SerialNum', serial_usrp, ...
    'ChannelMapping', 1, ...
    'CenterFrequency', freq_portadora, ...
    'Gain', 35, ...                      % <--- BAJADO a 35 dB para evitar saturación
    'MasterClockRate', master_clock, ...
    'InterpolationFactor', master_clock / fs);

%% 3. Inicializar Receptor (RF1 -> RX2)
rx = comm.SDRuReceiver(...
    'Platform', 'B210', ...
    'SerialNum', serial_usrp, ...
    'ChannelMapping', 2, ...
    'CenterFrequency', freq_portadora, ...
    'Gain', 25, ...                      % <--- BAJADO a 25 dB para evitar saturación
    'MasterClockRate', master_clock, ...
    'DecimationFactor', master_clock / fs, ...
    'SamplesPerFrame', muestras_frame, ...
    'OutputDataType', 'double');

limpieza_tx = onCleanup(@() release(tx));
limpieza_rx = onCleanup(@() release(rx));

%% 4. Generar señal continua de fase coherente y máxima amplitud segura
t = (0:muestras_frame-1).' / fs;
senal_tx = complex(cos(2*pi*freq_tono*t), sin(2*pi*freq_tono*t)) * 0.95;

%% 5. Ventana en tiempo real
fig = figure('Name', 'TX (RF0) y RX (RF1) Alta Potencia - 4.83 GHz', 'Color', 'w');
h_plot = plot(NaN, NaN, 'Color', [0 0.447 0.741], 'LineWidth', 1.3);
hold on;
xline((freq_portadora + freq_tono)/1e9, '--g', 'LineWidth', 1.5);
grid on;
xlabel('Frecuencia (GHz)');
ylabel('Potencia (dBFS)');
ylim([-110 0]);
legend('Señal recibida en RF1', 'Frecuencia transmitida (4.83025 GHz)', 'Location', 'northeast');

fprintf('>>> TRANSMITIENDO (Gain TX = 35 dB | Gain RX = 25 dB) <<<\n');
fprintf('Cierra la ventana para detener.\n\n');

%% 6. Bucle optimizado para evitar underflows y estabilizar la SNR
iter = 0;
% Pre-llenamos el buffer de transmisión con 4 tramas antes de empezar a leer
for k = 1:4
    transmitir_sdr(tx, senal_tx);
end

% Suavizado exponencial (media móvil) para estabilizar la lectura de SNR
potencia_db_suave = [];
alpha = 0.25; % Entre 0.1 (muy estable) y 1 (sin suavizado)

while ishandle(fig)
    iter = iter + 1;
    
    % Enviamos continuamente para que el buffer del USRP nunca se vacíe
    transmitir_sdr(tx, senal_tx);
    [potencia_db, eje_freq, potencia_max, freq_det] = recibir_sdr(rx, fs, freq_portadora);
    
    if ~isempty(potencia_db)
        if isempty(potencia_db_suave)
            potencia_db_suave = potencia_db;
        else
            potencia_db_suave = (1 - alpha) * potencia_db_suave + alpha * potencia_db;
        end
        
        % Solo dibujamos cada 10 iteraciones para no frenar el flujo USB
        if mod(iter, 10) == 0
            set(h_plot, 'XData', eje_freq / 1e9, 'YData', potencia_db_suave);
            title(sprintf('%.2f GHz | Pico: %.6f GHz (%.1f dBFS)', ...
                freq_portadora/1e9, freq_det/1e9, max(potencia_db_suave)));
            drawnow limitrate;
        end
    end
end