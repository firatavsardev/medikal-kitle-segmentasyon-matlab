function summary = summarize_methods(results)
% SUMMARIZE_METHODS Uc segmentasyon yonteminin ortalama ve std metriklerini toplar.
%
%   summary = summarize_methods(results)

fieldList = {'metrics_global', 'metrics_multi', 'metrics_proposed'};
nameList  = {'Gri Seviye + Global Otsu', ...
             'FLAIR + Çok Seviyeli Otsu', ...
             'Önerilen Hibrit + Morfoloji'};

nCases = numel(results);
summary = struct([]);

for mIdx = 1:numel(fieldList)
    fName = fieldList{mIdx};
    dices = zeros(nCases, 1);
    ious  = zeros(nCases, 1);
    sens  = zeros(nCases, 1);
    specs = zeros(nCases, 1);
    precs = zeros(nCases, 1);
    accs  = zeros(nCases, 1);
    for i = 1:nCases
        m = results(i).(fName);
        dices(i) = m.Dice;
        ious(i)  = m.IoU;
        sens(i)  = m.Sensitivity;
        specs(i) = m.Specificity;
        precs(i) = m.Precision;
        accs(i)  = m.Accuracy;
    end
    summary(mIdx).display_name     = nameList{mIdx};
    summary(mIdx).mean_Dice        = mean(dices);
    summary(mIdx).std_Dice         = std(dices);
    summary(mIdx).mean_IoU         = mean(ious);
    summary(mIdx).mean_Sensitivity = mean(sens);
    summary(mIdx).mean_Specificity = mean(specs);
    summary(mIdx).mean_Precision   = mean(precs);
    summary(mIdx).mean_Accuracy    = mean(accs);
end
end
