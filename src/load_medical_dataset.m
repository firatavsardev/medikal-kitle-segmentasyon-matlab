function dataset = load_medical_dataset(manifestPath)
% LOAD_MEDICAL_DATASET Medikal goruntu veri setini ve gercek maskeleri yukler.
%
%   dataset = load_medical_dataset(manifestPath)
%
%   Girdi:
%       manifestPath - data/manifest.csv dosyasinin yolu (istege bagli).
%
%   Cikti:
%       dataset      - Her vaka icin id, patient_id, original_file,
%                      source_dataset, image_path, mask_path, image ve
%                      gt_mask alanlarini iceren yapi (struct) dizisi.

if nargin < 1 || isempty(manifestPath)
    manifestPath = fullfile('data', 'manifest.csv');
end

if ~exist(manifestPath, 'file')
    error('Manifest dosyasi bulunamadi: %s', manifestPath);
end

fid = fopen(manifestPath, 'r');
if fid == -1
    error('Manifest dosyasi acilamadi: %s', manifestPath);
end

headerLine = fgetl(fid);
if ~ischar(headerLine)
    fclose(fid);
    error('Manifest dosyasi bos: %s', manifestPath);
end

records = struct([]);
idx = 0;

while ~feof(fid)
    lineStr = fgetl(fid);
    if ~ischar(lineStr)
        break;
    end
    lineStr = strtrim(lineStr);
    if isempty(lineStr)
        continue;
    end

    fields = parse_csv_line(lineStr);
    if numel(fields) < 6
        continue;
    end

    idx = idx + 1;
    caseId      = strtrim(fields{1});
    imgPath     = strtrim(fields{2});
    maskPath    = strtrim(fields{3});
    sourceName  = strtrim(fields{4});
    patientId   = strtrim(fields{5});
    origFile    = strtrim(fields{6});

    if ~exist(imgPath, 'file')
        fclose(fid);
        error('Goruntu dosyasi bulunamadi: %s', imgPath);
    end
    if ~exist(maskPath, 'file')
        fclose(fid);
        error('Maske dosyasi bulunamadi: %s', maskPath);
    end

    rawImg  = imread(imgPath);
    rawMask = imread(maskPath);
    if size(rawMask, 3) >= 3
        rawMask = rawMask(:, :, 1);
    end
    if islogical(rawMask)
        gtMask = rawMask;
    elseif max(rawMask(:)) <= 1
        gtMask = rawMask > 0;
    else
        gtMask = rawMask > 127;
    end

    if size(rawImg, 1) ~= size(gtMask, 1) || size(rawImg, 2) ~= size(gtMask, 2)
        fclose(fid);
        error('Goruntu ve maske boyutlari uyusmuyor: %s', caseId);
    end

    records(idx).id             = caseId;
    records(idx).patient_id     = patientId;
    records(idx).original_file  = origFile;
    records(idx).source_dataset = sourceName;
    records(idx).image_path     = imgPath;
    records(idx).mask_path      = maskPath;
    records(idx).image          = rawImg;
    records(idx).gt_mask        = gtMask;
end

fclose(fid);

if isempty(records)
    error('Manifest dosyasindan hicbir goruntu yuklenemedi.');
end

dataset = records;
end


function fields = parse_csv_line(lineStr)
% PARSE_CSV_LINE Tirnak icindeki virgulleri koruyarak CSV satirini ayristirir.
fields = {};
inQuotes = false;
token = '';
for k = 1:length(lineStr)
    ch = lineStr(k);
    if ch == '"'
        inQuotes = ~inQuotes;
    elseif ch == ',' && ~inQuotes
        fields{end + 1} = token; %#ok<AGROW>
        token = '';
    else
        token = [token, ch]; %#ok<AGROW>
    end
end
fields{end + 1} = token;
end
