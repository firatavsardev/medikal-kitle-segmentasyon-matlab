function m = compute_metrics(predMask, gtMask)
% COMPUTE_METRICS Segmentasyon basarim metriklerini piksel duzeyinde hesaplar.
%
%   m = compute_metrics(predMask, gtMask)
%
%   Hesaplanan metrikler:
%     TP, FP, TN, FN, Dice, IoU, Accuracy, Sensitivity, Specificity, Precision

pred = logical(predMask);
gt   = logical(gtMask);

TP = sum(pred(:) & gt(:));
FP = sum(pred(:) & ~gt(:));
TN = sum(~pred(:) & ~gt(:));
FN = sum(~pred(:) & gt(:));

epsVal = 1e-12;

if (2 * TP + FP + FN) == 0
    diceVal = 1.0;
else
    diceVal = (2 * TP) / (2 * TP + FP + FN + epsVal);
end

if (TP + FP + FN) == 0
    iouVal = 1.0;
else
    iouVal = TP / (TP + FP + FN + epsVal);
end

totalPx = TP + FP + TN + FN;
accVal  = (TP + TN) / max(totalPx, 1);

if (TP + FN) == 0
    sensVal = 1.0;
else
    sensVal = TP / (TP + FN);
end

if (TN + FP) == 0
    specVal = 1.0;
else
    specVal = TN / (TN + FP);
end

if (TP + FP) == 0
    precVal = 0.0;
else
    precVal = TP / (TP + FP);
end

m.TP          = TP;
m.FP          = FP;
m.TN          = TN;
m.FN          = FN;
m.Dice        = diceVal;
m.IoU         = iouVal;
m.Accuracy    = accVal;
m.Sensitivity = sensVal;
m.Specificity = specVal;
m.Precision   = precVal;
end
