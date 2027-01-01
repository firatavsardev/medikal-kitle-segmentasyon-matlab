function thresh = threshold_segmentation(prep, params)
% THRESHOLD_SEGMENTATION Uc farkli esikleme yontemi ile aday kitle maskeleri uretir.
%
%   thresh = threshold_segmentation(prep, params)
%
%   Yontemler (tum esikler yalnizca prep.brainROI icindeki piksellerden hesaplanir):
%     1) global_otsu     : Gri seviye + CLAHE goruntusu uzerinde Global Otsu (graythresh)
%     2) multi_otsu      : FLAIR-vurgulu harita uzerinde 2-seviyeli Otsu (multithresh)
%     3) hybrid_proposed : ROI istatistiksel esik (mu + k*sigma) ve alt sinir korumasi

roiMask = prep.brainROI;

% 1. Yontem: Standart Gri Seviye + Global Otsu
grayRoiVals = prep.gray_enhanced(roiMask);
if isempty(grayRoiVals)
    T_otsu = 0.5;
else
    T_otsu = graythresh(grayRoiVals(:)');
end
maskGlobalOtsu = imbinarize(prep.gray_enhanced, T_otsu) & roiMask;

% 2. Yontem: FLAIR-Vurgulu Harita + Cok Seviyeli Otsu (2 esik -> 3 sinif)
flairRoiVals = prep.enhanced(roiMask);
if isempty(flairRoiVals) || (max(flairRoiVals) - min(flairRoiVals)) < 1e-6
    T_multi = [0.25, 0.50];
else
    T_multi = multithresh(flairRoiVals, 2);
end
maskMultiOtsu = (prep.enhanced > T_multi(2)) & roiMask;

% 3. Yontem (Onerilen): Hibrit ROI Istatistiksel + Cok Seviyeli Otsu Esikleme
if isempty(flairRoiVals)
    muRoi    = 0;
    sigmaRoi = 0;
else
    muRoi    = mean(flairRoiVals);
    sigmaRoi = std(flairRoiVals);
end

T_stat   = muRoi + params.statK * sigmaRoi;
T_hybrid = max(T_stat, params.minAbsThresh);

maskHybrid = (prep.enhanced > T_hybrid) & roiMask;

% Eger hibrit esik hic piksel uretmezse cok seviyeli Otsu ust esigine geri don
if ~any(maskHybrid(:))
    T_hybrid   = T_multi(2);
    maskHybrid = maskMultiOtsu;
end

thresh.global_otsu     = maskGlobalOtsu;
thresh.multi_otsu      = maskMultiOtsu;
thresh.hybrid_proposed = maskHybrid;
thresh.T_otsu          = T_otsu;
thresh.T_multi         = T_multi;
thresh.T_stat          = T_stat;
thresh.T_hybrid        = T_hybrid;
end
