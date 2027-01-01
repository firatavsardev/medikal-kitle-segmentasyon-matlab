function morph = morphological_refinement(rawMask, intensityImg, roiMask, params)
% MORPHOLOGICAL_REFINEMENT Morfolojik islemler ve bilesen analizi ile kitleyi ayristirir.
%
%   morph = morphological_refinement(rawMask, intensityImg, roiMask, params)
%
%   Adimlar:
%     1) Kucuk gurultu lekelerinin temizlenmesi (bwareaopen)
%     2) Morfolojik acma (imopen) ile ince baglantilarin ve kenar cikintilarinin giderilmesi
%     3) Morfolojik kapama (imclose) ile kistik ceperdeki bosluklarin birlestirilmesi
%     4) Delik doldurma (imfill 'holes') ile kistik/nekrotik merkezlerin doldurulmasi
%     5) Alan, doluluk (Solidity), eksantriklik ve ortalama yogunluk puanlamasi ile
%        gercek kitle bileseninin (ve varsa baskin ikincil odagin) secilmesi

workMask = logical(rawMask) & logical(roiMask);

% 1. On alan temizligi
bwPre = bwareaopen(workMask, params.minAreaPre);

% 2. Morfolojik acma (Opening)
seOpen = strel('disk', params.openRadius, 0);
bwOpen = imopen(bwPre, seOpen);

% 3. Morfolojik kapama (Closing) -> Delik doldurma oncesi ceper birlestirme
seClose = strel('disk', params.closeRadius, 0);
bwClose = imclose(bwOpen, seClose);

% 4. Kistik veya nekrotik ic bosluklarin doldurulmasi
bwFill = imfill(bwClose, 'holes');

% 5. Kucuk artik bilesenlerin temizlenmesi
bwPost = bwareaopen(bwFill, params.minAreaPost);

% 6. Bagli bilesen analizi (Connected Component Analysis)
CC = bwconncomp(bwPost);
if CC.NumObjects == 0
    % Eger son temizlemede aday kalmazsa bwFill uzerinden en buyuk bileseni dene
    CC_fallback = bwconncomp(bwFill);
    if CC_fallback.NumObjects == 0
        finalMask = false(size(workMask));
        morph.after_open       = bwOpen;
        morph.after_close_fill = bwFill;
        morph.final_mask       = finalMask;
        morph.area_px          = 0;
        morph.solidity         = 0;
        morph.eccentricity     = 0;
        morph.num_components   = 0;
        return;
    else
        CC = CC_fallback;
        bwPost = bwFill;
    end
end

stats = regionprops(CC, 'Area', 'Solidity', 'Eccentricity', 'BoundingBox');
nComp = CC.NumObjects;

areas         = zeros(nComp, 1);
solidities    = zeros(nComp, 1);
eccentricities= zeros(nComp, 1);
meanIntens    = zeros(nComp, 1);
scores        = zeros(nComp, 1);
validFlags    = true(nComp, 1);

for k = 1:nComp
    areas(k)          = stats(k).Area;
    solidities(k)     = stats(k).Solidity;
    eccentricities(k) = stats(k).Eccentricity;
    pixIdx            = CC.PixelIdxList{k};
    meanIntens(k)     = mean(intensityImg(pixIdx));

    if solidities(k) < params.minSolidity || eccentricities(k) > params.maxEccentricity
        validFlags(k) = false;
    end
    scores(k) = areas(k) * (meanIntens(k) ^ 2) * max(solidities(k), 0.1);
end

if ~any(validFlags)
    validFlags(:) = true;
end

maskedScores = scores;
maskedScores(~validFlags) = -1;
[~, bestIdx] = max(maskedScores);

finalMask = false(size(workMask));
finalMask(CC.PixelIdxList{bestIdx}) = true;

% Cok odaklı / iki loblu kitleler icin (orn. mri_07) ikincil tutarli bileseni koru
bestArea   = areas(bestIdx);
bestIntens = meanIntens(bestIdx);
keptCount  = 1;

for k = 1:nComp
    if k ~= bestIdx && validFlags(k)
        if areas(k) >= params.secondaryAreaRatio * bestArea && ...
           meanIntens(k) >= params.secondaryIntensityRatio * bestIntens
            finalMask(CC.PixelIdxList{k}) = true;
            keptCount = keptCount + 1;
        end
    end
end

morph.after_open       = bwOpen;
morph.after_close_fill = bwFill;
morph.final_mask       = finalMask;
morph.area_px          = sum(finalMask(:));
morph.solidity         = solidities(bestIdx);
morph.eccentricity     = eccentricities(bestIdx);
morph.num_components   = keptCount;
end
