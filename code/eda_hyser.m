%% eda_hyser.m
% EDA анализ датасета Hyser / HD-sEMG
% Пункт 1.1 — загрузка и изучение структуры записи
clear;
clc;
close all;

%%  НАСТРОЙКА ПУТЕЙ
% Папка, в которой находится eda_hyser.m
script_dir = fileparts(mfilename('fullpath'));

% Корень проекта
repo_root = fileparts(script_dir);

% Папки проекта
data_dir    = fullfile(repo_root, 'data');
results_dir = fullfile(repo_root, 'results');
figures_dir = fullfile(repo_root, 'docs', 'figures');

% Создание папок, если их нет
if ~isfolder(results_dir)
    mkdir(results_dir);
end

if ~isfolder(figures_dir)
    mkdir(figures_dir);
end

%%  1.1. ЗАГРУЗКА И СТРУКТУРА ЗАПИСИ

% subject01 / session1 / maintenance_raw_sample1
record_name = 'maintenance_raw_sample1';
record_dir = fullfile(data_dir, 'subject01_session1');
hea_file = fullfile(record_dir, [record_name '.hea']);
dat_file = fullfile(record_dir, [record_name '.dat']);

%%  Проверка файлов
if ~isfile(hea_file)
    error('Не найден файл .hea:\n%s', hea_file);
end
if ~isfile(dat_file)
    error('Не найден файл .dat:\n%s', dat_file);
end

%%  ЧТЕНИЕ HEADER (.hea)
fprintf('ЧТЕНИЕ HEADER\n');

fid = fopen(hea_file, 'r');

if fid == -1
    error('Не удалось открыть файл: %s', hea_file);
end

% Считываем все строки header
header_lines = {};
line = fgetl(fid);

while ischar(line)
    header_lines{end + 1} = line; %#ok<AGROW>
    line = fgetl(fid);
end

fclose(fid);

%% Основная строка header
first_line = strsplit(strtrim(header_lines{1}));
record_name_header = first_line{1};
n_channels = str2double(first_line{2});
fs = str2double(first_line{3});
n_samples = str2double(first_line{4});

fprintf('Имя записи:          %s\n', record_name_header);
fprintf('Количество каналов:  %d\n', n_channels);
fprintf('Частота дискретизации: %.0f Гц\n', fs);
fprintf('Количество отсчётов: %d\n', n_samples);

%  ИНФОРМАЦИЯ О КАНАЛАХ
channel_names = cell(n_channels, 1);
gains = zeros(n_channels, 1);
baselines = zeros(n_channels, 1);

for ch = 1:n_channels
    parts = strsplit(strtrim(header_lines{ch + 1}));


% Имя канала
    channel_names{ch} = parts{end};

% Gain
    gain_field = parts{3};
    gain_match = regexp(gain_field, '^([0-9.+-]+)', 'tokens');

    if ~isempty(gain_match)
        gains(ch) = str2double(gain_match{1}{1});
    else
        gains(ch) = 1;
    end

% Baseline
    baseline_match = regexp(gain_field, '\((-?\d+)\)', 'tokens');

    if isempty(baseline_match)
        baselines(ch) = 0;
    else
        baselines(ch) = str2double(baseline_match{1}{1});
    end
end

%%  ВЫВОД ИНФОРМАЦИИ О КАНАЛАХ
fprintf('\n');
fprintf('Первые 10 каналов:\n');

for ch = 1:min(10, n_channels)
    fprintf('%3d: %s\n', ch, channel_names{ch});
end

%%  ЧТЕНИЕ БИНАРНОГО ФАЙЛА (.dat)
fprintf('\n');
fprintf('ЧТЕНИЕ .DAT\n');

fid = fopen(dat_file, 'r', 'ieee-le');

if fid == -1
    error('Не удалось открыть файл: %s', dat_file);
end

% В датасете используются 16-битные знаковые значения
raw = fread(fid, [n_channels, n_samples], 'int16=>double');
fclose(fid);

%%  ПРОВЕРКА РАЗМЕРНОСТИ
fprintf('Размер считанной матрицы: %d × %d\n', size(raw, 1), size(raw, 2));
if size(raw, 2) ~= n_samples
    warning(['Количество отсчётов из .dat (%d) ', 'не совпадает с .hea (%d).'], size(raw, 2), n_samples);
    n_samples = size(raw, 2);
end

%%  ПРЕОБРАЗОВАНИЕ В ФИЗИЧЕСКИЕ ЕДИНИЦЫ
emg = zeros(n_channels, n_samples);
for ch = 1:n_channels
    emg(ch, :) = (raw(ch, :) - baselines(ch))./ gains(ch);
end


%%  ОСНОВНАЯ СТРУКТУРА DATA
data = struct();

data.record_name = record_name_header;
data.emg = emg;
data.fs = fs;
data.channels = channel_names;
data.n_channels = n_channels;
data.n_samples = n_samples;
data.duration = n_samples / fs;
data.gains = gains;
data.baselines = baselines;

%%  ИНФОРМАЦИЯ О ЗАПИСИ
fprintf('\n');
fprintf('СТРУКТУРА DATA\n');
fprintf('data.emg       : %d × %d, %s\n', size(data.emg, 1), size(data.emg, 2), class(data.emg));
fprintf('data.fs        : %d × %d, %s\n', size(data.fs, 1), size(data.fs, 2), class(data.fs));
fprintf('data.channels  : %d × %d, %s\n', size(data.channels, 1), size(data.channels, 2), class(data.channels));
fprintf('data.n_channels: %d × %d, %s\n', size(data.n_channels, 1),  size(data.n_channels, 2), class(data.n_channels));
fprintf('data.n_samples : %d × %d, %s\n', size(data.n_samples, 1), size(data.n_samples, 2), class(data.n_samples));
fprintf('data.duration  : %d × %d, %s\n', size(data.duration, 1), size(data.duration, 2), class(data.duration));

%%  ТАБЛИЦА 1.1 — ПЕРЕМЕННЫЕ

Variable = {
    'emg'
    'fs'
    'channels'
    'n_channels'
    'n_samples'
    'duration'
    };

Size = {
    sprintf('%d × %d', size(data.emg, 1), size(data.emg, 2))
    sprintf('%d × %d', size(data.fs, 1), size(data.fs, 2))
    sprintf('%d × %d', size(data.channels, 1), size(data.channels, 2))
    sprintf('%d × %d', size(data.n_channels, 1), size(data.n_channels, 2))
    sprintf('%d × %d', size(data.n_samples, 1), size(data.n_samples, 2))
    sprintf('%d × %d', size(data.duration, 1), size(data.duration, 2))
    };

Type = {
    class(data.emg)
    class(data.fs)
    class(data.channels)
    class(data.n_channels)
    class(data.n_samples)
    class(data.duration)
    };

Description = {
    'Матрица HD-sEMG сигналов'
    'Частота дискретизации ЭМГ, Гц'
    'Названия каналов'
    'Количество каналов'
    'Количество отсчётов'
    'Длительность записи, с'
    };

variable_table = table(Variable, Size, Type, Description);

fprintf('\n');
fprintf('ТАБЛИЦА 1.1 — ПЕРЕМЕННЫЕ\n');

disp(variable_table);

%  СОХРАНЕНИЕ ТАБЛИЦЫ
writetable(variable_table, fullfile(results_dir, 'table_1_1_variables.csv'));

%%  ГРАФИК ОДНОГО КАНАЛА
t = (0:data.n_samples - 1) / data.fs;

figure('Color', 'w');
plot(t, data.emg(1, :));

xlabel('Время, с');
ylabel('Амплитуда, В');
title(sprintf('HD-sEMG: канал %s', data.channels{1}));

grid on;
saveas(gcf, fullfile(figures_dir, 'fig_1_1_example_channel.png'));

fprintf('Размер EMG: %d × %d\n', size(data.emg, 1), size(data.emg, 2));
fprintf('Fs: %.0f Гц\n', data.fs);
fprintf('Длительность: %.3f с\n', data.duration);

%%  1.2. ВРЕМЕННЫЕ СИГНАЛЫ НЕСКОЛЬКИХ КАНАЛОВ

channels_to_plot = [1 50 100 150 200 256];

figure('Color','w');
hold on;

for ch = channels_to_plot
    plot(t, data.emg(ch,:));
end

xlabel('Время, с');
ylabel('Амплитуда');
title('HD-sEMG: временные сигналы выбранных каналов');

legend( ...
    arrayfun(@(x) sprintf('Канал %d',x), ...
    channels_to_plot, ...
    'UniformOutput',false));

grid on;

saveas(gcf, ...
    fullfile(figures_dir,'fig_1_2_multiple_channels.png'));
%% Временные сигналы нескольких каналов

channels_to_plot = [1 50 100 150 200 256];

figure('Color','w');

for i = 1:length(channels_to_plot)

    ch = channels_to_plot(i);

    subplot(length(channels_to_plot),1,i);
    plot(t, data.emg(ch,:));

    ylabel(sprintf('Ch %d', ch));
    grid on;

    if i == 1
        title('HD-sEMG: временные сигналы выбранных каналов');
    end

    if i == length(channels_to_plot)
        xlabel('Время, с');
    end

end

saveas(gcf, ...
    fullfile(figures_dir,'fig_1_2_multiple_channels.png'));

%%  1.3. СТАТИСКИКА ВСЕХ КАНАЛОВ И HEATMAP (min, max, mean...)

min_val = min(data.emg, [], 2);
max_val = max(data.emg, [], 2);
mean_val = mean(data.emg, 2);
std_val = std(data.emg, 0, 2);
rms_val = sqrt(mean(data.emg.^2, 2));

channel_stats = table( ...
    (1:data.n_channels)', ...
    min_val, ...
    max_val, ...
    mean_val, ...
    std_val, ...
    rms_val, ...
    'VariableNames', ...
    {'Channel','Min','Max','Mean','Std','RMS'});

disp(channel_stats);

writetable(channel_stats, ...
    fullfile(results_dir, 'table_1_3_channel_statistics.csv'));

%% Heatmap активности матриц во времени
window_ms = 128;
window_samples = round(window_ms / 1000 * data.fs);

n_windows = floor(data.n_samples / window_samples);
time_windows = ((0:n_windows-1) * window_samples + window_samples/2) / data.fs;

rms_maps = zeros(64, n_windows, 4);

for matrix = 1:4
    channels = (matrix-1)*64 + (1:64);
    for w = 1:n_windows

        idx_start = (w-1)*window_samples + 1;
        idx_end = w*window_samples;

        signal_window = data.emg(channels, idx_start:idx_end);

        rms_maps(:,w,matrix) = sqrt(mean(signal_window.^2, 2));
    end
end

max_rms = max(rms_maps(:));

% Построение heatmap
figure('Color','w');

for matrix = 1:4
    subplot(2,2,matrix);
    imagesc( ...
        time_windows, ...
        1:64, ...
        rms_maps(:,:,matrix));
    axis xy;
    caxis([0 max_rms]);
    colorbar;
    xlabel('Время, с');
    ylabel('Канал');
    title(sprintf('Матрица %d', matrix));
end

sgtitle(sprintf('HD-sEMG активность во времени'));
saveas(gcf, fullfile(figures_dir, 'fig_1_3_hdsemg_time_heatmap.png'));
