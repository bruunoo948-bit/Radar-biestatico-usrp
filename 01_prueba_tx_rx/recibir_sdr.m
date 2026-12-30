function [potencia_db, eje_freq, potencia_max, freq_detectada] = recibir_sdr(rx, fs, freq_portadora)
% Captura una trama desde el puerto RX2 de RF1
[senal_rx, len] = rx();

if len == 0
    potencia_db = [];
    eje_freq = [];
    potencia_max = NaN;
    freq_detectada = NaN;
    return;
end

N = length(senal_rx);

% Eliminar componente DC central
senal_sin_dc = senal_rx - mean(senal_rx);

% Aplicar ventana de Hanning y calcular FFT
ventana = hanning(N);
espectro = fftshift(fft(senal_sin_dc .* ventana));
potencia_db = 20 * log10(abs(espectro) / sum(ventana) + eps);

% Eje de frecuencias real
eje_freq = linspace(-fs/2, fs/2, N).' + freq_portadora;

% Buscar pico máximo
[potencia_max, idx] = max(potencia_db);
freq_detectada = eje_freq(idx);
end