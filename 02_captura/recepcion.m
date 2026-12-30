%% Script 1: Captura limpia de 5 segundos (2 TX / 2 RX) - USRP 2901 / B210
clear; clc; close all;

% Parámetros
serial_usrp    = '30B56E4';
freq_portadora = 0.6e9;       % Cambiadlo si usáis otra banda (ej. 2.45e9 o 5.80e9)
fs             = 2e6;         % 2 MSps -> 5 segundos = 10 millones de muestras por canal
duracion_seg   = 5;
master_clock   = 16e6;
freq_tono      = 250e3;
muestras_frame = 4096;
txGain         = 35;
rxGain         = 25;

numFrames = ceil((duracion_seg * fs) / muestras_frame);

% Pre-reservamos memoria (en 'single' para que ocupe la mitad y vaya más rápido)
rx1_all = complex(zeros(muestras_frame * numFrames, 1, 'single'));
rx2_all = complex(zeros(muestras_frame * numFrames, 1, 'single'));

% Transmisor 2 TX (Canal 1 = tono, Canal 2 = ceros)
tx = comm.SDRuTransmitter(...
    'Platform', 'B210', ...
    'SerialNum', serial_usrp, ...
    'ChannelMapping', [1 2], ...
    'CenterFrequency', freq_portadora, ...
    'Gain', [txGain 0], ...
    'MasterClockRate', master_clock, ...
    'InterpolationFactor', master_clock / fs);

% Receptor 2 RX coherente
rx = comm.SDRuReceiver(...
    'Platform', 'B210', ...
    'SerialNum', serial_usrp, ...
    'ChannelMapping', [1 2], ...
    'CenterFrequency', freq_portadora, ...
    'Gain', [rxGain rxGain], ...
    'MasterClockRate', master_clock, ...
    'DecimationFactor', master_clock / fs, ...
    'SamplesPerFrame', muestras_frame, ...
    'OutputDataType', 'single');

limpieza_tx = onCleanup(@() release(tx));
limpieza_rx = onCleanup(@() release(rx));

% Señal TX continua (2 columnas)
t = (0:muestras_frame-1).' / fs;
tono = single(complex(cos(2*pi*freq_tono*t), sin(2*pi*freq_tono*t)) * 0.95);
senal_tx = [tono, zeros(muestras_frame, 1, 'single')];

% Pre-llenamos buffer TX y descartamos primeros frames RX para estabilizar PLL
for k = 1:5
    tx(senal_tx);
    rx();
end

fprintf('>>> GRABANDO %d SEGUNDOS... ¡Muévete ahora delante de las antenas! <<<\n', duracion_seg);
tic;
idx = 1;
for f = 1:numFrames
    tx(senal_tx);
    [rxData, len] = rx();
    if len == muestras_frame
        rx1_all(idx:idx+muestras_frame-1) = rxData(:,1);
        rx2_all(idx:idx+muestras_frame-1) = rxData(:,2);
        idx = idx + muestras_frame;
    end
end
fprintf('¡Captura terminada en %.2f s! Muestras válidas: %d\n', toc, idx-1);

% Recortamos si hubo algún frame vacío
rx1_all = rx1_all(1:idx-1);
rx2_all = rx2_all(1:idx-1);

% Guardamos todo en un archivo .mat
save('captura_radar_5s.mat', 'rx1_all', 'rx2_all', 'fs', 'freq_portadora', 'freq_tono', 'muestras_frame');
disp('Guardado en: captura_radar_5s.mat');