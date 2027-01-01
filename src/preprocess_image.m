function prep = preprocess_image(rawImg, params)
% PREPROCESS_IMAGE Medikal MR goruntulerine on isleme asamalari uygular.
%
%   prep = preprocess_image(rawImg, params)
%
%   Uygulanan adimlar:
%     1) Gri seviyeye donusturme (rgb2gray) ve [0, 1] normalize etme (im2double)
%     2) Kafatasi ve arka plan dislama (imfill + en buyuk bilesen + erozyon)
%     3) Gurultu giderme (medfilt2 + imgaussfilt)
%     4) Kontrast iyilestirme (CLAHE / adapthisteq ve ROI tabanli imadjust)
%     5) Cok sekansli TCGA-LGG MR goruntuleri icin FLAIR-vurgulu harita uretimi

imgD = im2double(rawImg);

% 1. Gri seviyeye donusturme
if size(imgD, 3) >= 3
    grayImg = rgb2gray(imgD);
else
    grayImg = imgD;
end

% 2. Kafa/beyin bolgesi ROI cikarimi (cerceve arka plan tabanini uyarlamali olarak disla)
borderVals = [grayImg(1, :), grayImg(end, :), grayImg(:, 1)', grayImg(:, end)'];
bgFloor    = median(borderVals(:));
effBgThresh = max(params.bgThreshold, bgFloor + 0.04);
headMask   = grayImg > effBgThresh;
headMask = imfill(headMask, 'holes');
headMask = keep_largest_component(headMask);
if any(headMask(:))
    seRoi = strel('disk', params.roiErodeRadius, 0);
    brainROI = imerode(headMask, seRoi);
    if ~any(brainROI(:))
        brainROI = headMask;
    end
else
    brainROI = true(size(grayImg));
end

% 3a. Standart gri seviye gurultu giderme ve CLAHE kontrast iyilestirme
medGray      = medfilt2(grayImg, [params.medianKernel, params.medianKernel]);
denoisedGray = imgaussfilt(medGray, params.gaussSigma);
claheGray    = adapthisteq(denoisedGray, 'ClipLimit', params.claheClipLimit, 'NumTiles', [8, 8]);
grayEnh      = normalize_in_roi(claheGray, brainROI, params.roiClipQuantile);

% 3b. Cok sekansli MR (R: Pre-T1, G: FLAIR, B: Post-T1) icin FLAIR-vurgulu kanal
if size(imgD, 3) >= 3
    R = imgD(:, :, 1);
    G = imgD(:, :, 2);
    B = imgD(:, :, 3);
    flairRaw = max(0, G - params.flairWeight * (R + B));
else
    flairRaw = grayImg;
end

% Gurultu giderme: tuz-biber gurultusu icin medyan + Gauss yumusatma
medFlair      = medfilt2(flairRaw, [params.medianKernel, params.medianKernel]);
denoisedFlair = imgaussfilt(medFlair, params.gaussSigma);

% Kontrast iyilestirme: ROI ici histogram germe (imadjust)
enhancedFlair = normalize_in_roi(denoisedFlair, brainROI, params.roiClipQuantile);

% Sonuclari yapi icinde topla
prep.gray          = grayImg;
prep.brainROI      = brainROI;
prep.gray_denoised = denoisedGray;
prep.gray_enhanced = grayEnh;
prep.flair_raw     = flairRaw;
prep.med           = medFlair;
prep.denoised      = denoisedFlair;
prep.enhanced      = enhancedFlair;
end


function outImg = normalize_in_roi(inImg, roiMask, qHigh)
% NORMALIZE_IN_ROI Goruntuyu yalnizca ROI piksellerine gore [0, 1] araligina gerer.
roiVals = sort(inImg(roiMask));
if isempty(roiVals)
    outImg = mat2gray(inImg);
    return;
end
hiIdx = max(1, min(numel(roiVals), round(qHigh * numel(roiVals))));
hiVal = roiVals(hiIdx);
if hiVal <= 1e-6
    outImg = zeros(size(inImg));
else
    clamped = min(inImg, hiVal);
    outImg  = imadjust(clamped, [0, hiVal], [0, 1]);
end
outImg = outImg .* double(roiMask);
end


function largestMask = keep_largest_component(binMask)
% KEEP_LARGEST_COMPONENT Ikili maskede yalnizca en buyuk bagli bileseni tutar.
CC = bwconncomp(binMask);
if CC.NumObjects == 0
    largestMask = binMask;
    return;
end
areas = zeros(CC.NumObjects, 1);
for k = 1:CC.NumObjects
    areas(k) = numel(CC.PixelIdxList{k});
end
[~, maxIdx] = max(areas);
largestMask = false(size(binMask));
largestMask(CC.PixelIdxList{maxIdx}) = true;
end
