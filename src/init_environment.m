function init_environment()
% INIT_ENVIRONMENT MATLAB veya GNU Octave calisma ortamini hazirlar.
%
%   init_environment()
%
%   - src/ klasorunu arama yoluna ekler.
%   - GNU Octave uzerinde calisiliyorsa 'image' paketini yukler ve Qt grafik
%     arka ucunu (headless figure destegi icin) ayarlar.
%   - Yalnızca mevcut ortamda eksik olan MATLAB fonksiyonlari icin
%     src/compat/ uyumluluk klasorunu etkinlestirir.

rootDir = fileparts(fileparts(mfilename('fullpath')));
srcDir  = fullfile(rootDir, 'src');
compDir = fullfile(srcDir, 'compat');

addpath(srcDir);

isOctave = (exist('OCTAVE_VERSION', 'builtin') ~= 0);

if isOctave
    pkg('load', 'image');
    try
        graphics_toolkit('qt');
    catch
        % Qt yoksa mevcut grafik arka ucu kullanilir
    end
else
    if ~license('test', 'Image_Toolbox')
        warning('Image Processing Toolbox lisansi aktif gorunmuyor; eksik fonksiyonlar icin compat kullanilacak.');
    end
end

requiredFuncs = {'adapthisteq', 'multithresh', 'imoverlay', 'imgaussfilt', 'imbinarize'};
needsCompat = false;
for k = 1:numel(requiredFuncs)
    if exist(requiredFuncs{k}, 'file') == 0 && exist(requiredFuncs{k}, 'builtin') == 0
        needsCompat = true;
        break;
    end
end

if needsCompat && exist(compDir, 'dir')
    addpath(compDir);
end
end
