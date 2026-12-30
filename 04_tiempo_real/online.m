%% Radar Biestático Doppler en TIEMPO REAL (con búfer USB seguro)
clear; clc; close all;

%% 1. Parámetros de RF y señal
serial_num = '30B56E4';
fc         = 0.6e9;        % 600 MHz
fs         = 1e6;          % 1 MSps
freq_tono  = 250e3;        % Tono continuo en +250 kHz
gain_tx    = 35;           % dB
gain_rx    = 25;           % dB

% Frames pequeños para que el USB no se bloquee (8 ms)
N_frame         = 8192;
frames_por_col  = 25;      % 25 * 8192 ≈ 204,800 muestras (~0.2 s por columna)
N_bloque        = N_frame * frames_por_col;

factor_dec      = 512;     % 1 MSps / 512 ≈ 1.95 kSps
fs_d            = fs / factor_dec;
N_fft           = 1024;
ventana_s       = 8;       % 8 segundos visibles
num_cols        = round(ventana_s / (N_bloque / fs));

%% 2. Configurar TX y RX en USRP-2901
tx = comm.SDRuTransmitter( ...
    'Platform',            'B210', ...
    'SerialNum',           serial_num, ...
    'CenterFrequency',     fc, ...
    'MasterClockRate',     16e6, ...
    'InterpolationFactor', 16e6 / fs, ...
    'Gain',                gain_tx, ...
    'ChannelMapping',      [1 2], ...
    'EnableBurstMode',     false);

rx = comm.SDRuReceiver( ...
    'Platform',            'B210', ...
    'SerialNum',           serial_num, ...
    'CenterFrequency',     fc, ...
    'MasterClockRate',     16e6, ...
    'DecimationFactor',    16e6 / fs, ...
    'Gain',                gain_rx, ...
    'ChannelMapping',      [1 2], ...
    'SamplesPerFrame',     N_frame, ...
    'OutputDataType',      'single', ...
    'EnableBurstMode',     false);

t_tx    = (0:N_frame-1).' / fs;
tono_tx = single(0.7 * exp(1j * 2 * pi * freq_tono * t_tx));
tx_data = [tono_tx, complex(zeros(N_frame, 1, 'single'))];

%% 3. Preparar gráfica
f_eje = linspace(-fs_d/2, fs_d/2, N_fft);
t_eje = linspace(-ventana_s, 0, num_cols);
S_mat = -45 * ones(N_fft, num_cols, 'single');

fig = figure('Name', 'Radar Doppler en Tiempo Real (Cierra para parar)', ...
             'Color', 'w', 'Position', [100 100 950 520]);
h_img = imagesc(t_eje, f_eje, S_mat);
axis xy; colormap jet; colorbar; caxis([-40 0]); ylim([-100 100]);
xlabel('Tiempo relativo (s)'); ylabel('Desplazamiento Doppler (Hz)');
h_title = title('Espectrograma Doppler de RF0 limpia (Iniciando...)');
drawnow; % Fuerza a pintar la ventana antes de entrar al bucle

%% 4. Variables de estado y búfer
fase_acum     = 0;
w_hann        = hann(floor(N_bloque / factor_dec));
alpha_suave   = 0;
primer_bloque = true;

buf_r1 = zeros(N_bloque, 1, 'single');
buf_r2 = zeros(N_bloque, 1, 'single');
idx_f  = 0;

% Descartar arranque
for k = 1:10
    tx(tx_data);
    rx();
end

fprintf('Radar en tiempo real iniciado. Cierra la figura para detener.\n');

%% 5. Bucle principal
try
    while ishandle(fig)
        tx(tx_data);
        [rx_data, data_len] = rx();

        if data_len < N_frame
            continue;
        end

        % Guardar frame en el búfer
        ini = idx_f * N_frame + 1;
        fin = ini + N_frame - 1;
        buf_r1(ini:fin) = rx_data(:, 1);
        buf_r2(ini:fin) = rx_data(:, 2);
        idx_f = idx_f + 1;

        % Cuando se llena el búfer (~0.2 s), procesamos y pintamos
        if idx_f >= frames_por_col
            idx_f = 0;

            r1 = double(buf_r1) - mean(double(buf_r1));
            r2 = double(buf_r2) - mean(double(buf_r2));

            % Cancelación adaptativa suave
            alpha_k = (r2' * r1) / (r2' * r2 + 1e-12);
            if primer_bloque
                alpha_suave = alpha_k;
                primer_bloque = false;
            else
                alpha_suave = 0.85 * alpha_suave + 0.15 * alpha_k;
            end
            r1_limpia = r1 - alpha_suave * r2;

            % Bajar +250 kHz a 0 Hz con fase continua
            t_b = (0:N_bloque-1).' / fs;
            osc = exp(-1j * (2 * pi * freq_tono * t_b + fase_acum));
            fase_acum = mod(fase_acum + 2 * pi * freq_tono * (N_bloque / fs), 2 * pi);
            r1_base = r1_limpia .* osc;

            % Decimación rápida
            n_m = floor(N_bloque / factor_dec);
            r1_d = mean(reshape(r1_base(1:n_m*factor_dec), factor_dec, n_m), 1).';

            % FFT y nueva columna
            E_col = abs(fftshift(fft(r1_d .* w_hann, N_fft))).^2;
            E_dB  = single(10 * log10(E_col + 1e-12));
            E_dB  = E_dB - max(E_dB(:));

            S_mat(:, 1:end-1) = S_mat(:, 2:end);
            S_mat(:, end)     = E_dB;

            canc_dB = 10 * log10(mean(abs(r1).^2) / (mean(abs(r1_limpia).^2) + 1e-12));
            set(h_img, 'CData', S_mat);
            set(h_title, 'String', sprintf('Doppler en Tiempo Real | Cancelación: %.1f dB', canc_dB));
            drawnow limitrate;
        end
    end
catch ME
    warning('Bucle detenido: %s', ME.message);
end

%% 6. Liberar hardware
release(tx);
release(rx);
fprintf('Hardware USRP liberado correctamente.\n');