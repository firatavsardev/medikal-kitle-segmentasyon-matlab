function J = adapthisteq(I, varargin)
% ADAPTHISTEQ Kontrast Sinirli Adaptif Histogram Esitleme (CLAHE) uyumluluk fonksiyonu.
%
%   J = adapthisteq(I, 'ClipLimit', 0.01, 'NumTiles', [8, 8])
%
%   Zuiderveld (1994) CLAHE algoritmasini gercekler. Yalnizca ortamdaki
%   Image Processing Toolbox bu fonksiyonu saglamiyorsa yuklenir.

clipLimit = 0.01;
numTiles  = [8, 8];

for k = 1:2:numel(varargin)
    if k + 1 <= numel(varargin)
        pname = lower(char(varargin{k}));
        if strcmp(pname, 'cliplimit')
            clipLimit = double(varargin{k + 1});
        elseif strcmp(pname, 'numtiles')
            numTiles = double(varargin{k + 1});
        end
    end
end

inClass = class(I);
img = im2double(I);
if size(img, 3) >= 3
    img = rgb2gray(img);
end
img = min(max(img, 0), 1);

[rows, cols] = size(img);
nTR = max(2, round(numTiles(1)));
nTC = max(2, round(numTiles(2)));
nBins = 256;

% Pikselleri [1, 256] histogram indekslerine donustur
qImg = min(nBins, max(1, floor(img * (nBins - 1)) + 1));

rowEdges = round(linspace(1, rows + 1, nTR + 1));
colEdges = round(linspace(1, cols + 1, nTC + 1));

% Her karo (tile) icin kirpilmis CDF haritalarini hesapla
cdfs = zeros(nTR, nTC, nBins);
rowCenters = zeros(nTR, 1);
colCenters = zeros(nTC, 1);

for ti = 1:nTR
    r1 = rowEdges(ti);
    r2 = max(r1, rowEdges(ti + 1) - 1);
    rowCenters(ti) = 0.5 * (r1 + r2);
    for tj = 1:nTC
        c1 = colEdges(tj);
        c2 = max(c1, colEdges(tj + 1) - 1);
        if ti == 1
            colCenters(tj) = 0.5 * (c1 + c2);
        end

        tile = qImg(r1:r2, c1:c2);
        nPix = numel(tile);
        h = accumarray(tile(:), 1, [nBins, 1]);

        % Kontrast sinirlama ve artan pikselleri dagitma
        avgBin = nPix / nBins;
        clipPx = max(1, round(avgBin + clipLimit * (nPix - avgBin)));
        excess = sum(max(0, h - clipPx));
        h = min(h, clipPx);

        redist = floor(excess / nBins);
        remPx  = excess - redist * nBins;
        h = h + redist;
        if remPx > 0
            step = max(1, floor(nBins / remPx));
            idx = 1:step:nBins;
            idx = idx(1:min(remPx, numel(idx)));
            h(idx) = h(idx) + 1;
        end

        cdf = cumsum(h) / max(sum(h), 1);
        cdfs(ti, tj, :) = cdf;
    end
end

% Karo merkezleri arasinda cift dogrusal (bilinear) interpolasyon
[CC, RR] = meshgrid(1:cols, 1:rows);

% Her piksel icin sol/sag ve ust/alt karo indeksleri ile agirliklari bul
ti1 = ones(rows, 1);
ti2 = ones(rows, 1);
wy  = zeros(rows, 1);
for r = 1:rows
    if r <= rowCenters(1)
        ti1(r) = 1; ti2(r) = 1; wy(r) = 0;
    elseif r >= rowCenters(nTR)
        ti1(r) = nTR; ti2(r) = nTR; wy(r) = 0;
    else
        k = find(rowCenters <= r, 1, 'last');
        ti1(r) = k;
        ti2(r) = k + 1;
        wy(r)  = (r - rowCenters(k)) / max(rowCenters(k + 1) - rowCenters(k), eps);
    end
end

tj1 = ones(1, cols);
tj2 = ones(1, cols);
wx  = zeros(1, cols);
for c = 1:cols
    if c <= colCenters(1)
        tj1(c) = 1; tj2(c) = 1; wx(c) = 0;
    elseif c >= colCenters(nTC)
        tj1(c) = nTC; tj2(c) = nTC; wx(c) = 0;
    else
        k = find(colCenters <= c, 1, 'last');
        tj1(c) = k;
        tj2(c) = k + 1;
        wx(c)  = (c - colCenters(k)) / max(colCenters(k + 1) - colCenters(k), eps);
    end
end

TI1 = repmat(ti1, 1, cols);
TI2 = repmat(ti2, 1, cols);
WY  = repmat(wy,  1, cols);
TJ1 = repmat(tj1, rows, 1);
TJ2 = repmat(tj2, rows, 1);
WX  = repmat(wx,  rows, 1);

idx11 = sub2ind([nTR, nTC, nBins], TI1, TJ1, qImg);
idx12 = sub2ind([nTR, nTC, nBins], TI1, TJ2, qImg);
idx21 = sub2ind([nTR, nTC, nBins], TI2, TJ1, qImg);
idx22 = sub2ind([nTR, nTC, nBins], TI2, TJ2, qImg);

topVal = (1 - WX) .* cdfs(idx11) + WX .* cdfs(idx12);
botVal = (1 - WX) .* cdfs(idx21) + WX .* cdfs(idx22);
outD   = (1 - WY) .* topVal + WY .* botVal;
outD   = min(max(outD, 0), 1);

if strcmp(inClass, 'uint8')
    J = uint8(round(outD * 255));
elseif strcmp(inClass, 'uint16')
    J = uint16(round(outD * 65535));
else
    J = outD;
end
end
