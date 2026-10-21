# تحضير A52s Stock One UI 6.1 — Binary B

## الحالة الحالية

هذا فرع تحضير مستقل باسم `a52sxq-stock-oneui61-binary-b`. لم يتم تشغيل GitHub Actions، ولم يُنزّل firmware، ولم يُبنَ ملف ROM أو يُفلّش على هاتف. **لا تستخدم هذا الفرع أو أي ZIP لاحق للتفليش قبل اكتمال البناء والفحص واختبار جهاز فعلي.**

الهدف الأولي هو **Galaxy A52s 5G SM-A528B** (`a52sxq`) فقط. لا يُفترض دعم SM-A528N أو أجهزة A52 الأخرى من دون إعداد وفحص مستقلين.

## مصدر النظام والفيرموير

- مصدر النظام والهدف كلاهما A52s Stock: وضع البناء `self`، وليس A73 One UI 7.
- الموديل/المنطقة المثبتة في إعداد التحميل: `SM-A528B/BTU`.
- إصدار Samsung المثبت في importer: `A528BXXSBGYI3/A528BOXMBGYI3/A528BXXSBGYI3/A528BXXSBGYI3`.
- سجل Samsung لمنطقة XSG: [SM-A528B XSG update history](https://doc.samsungmobile.com/sm-a528b/xsg/doc.html).
- سجل Samsung لمنطقة XEF: [SM-A528B XEF update history](https://doc.samsungmobile.com/sm-a528b/xef/doc.html).
- صفحة NcX الأصلية تسجل أن إصدار يونيو 2024 كان مبنيًا على `A528BXXS8GXEA` ويتطلب revision 8: [NcX One UI 6.1 XDA thread](https://xdaforums.com/t/rom-ota-encryption-ncx-oneui-6-rom-sm-a528b.4646417/).
- موضوع UN1CA لـ A52s يذكر دعم bootloader revisions حتى 11، ويشترط Android 14 bootloader: [UN1CA A52s XDA thread](https://xdaforums.com/t/rom-14-a528b-n-un1ca-2-5-6-one-ui-6-1-1-for-galaxy-a52s-5g-07-04-2025.4647289/).

مرجع إعداد UN1CA القديم لـ A52s يطابق `TARGET_HAS_SYSTEM_EXT=false` ويستخدم `ext4`. لذلك أبقينا علم `system_ext` كما هو في إعداد A52s المرجعي، وأعدنا نظام الملفات إلى `ext4` عند اعتماد A52s Stock مباشرة. وثُبّتت مجموعة super باسم `qti_dynamic_partitions` بدل استنتاجها من مصدر A73.

## تشغيل البناء

ملف GitHub Actions في هذا الفرع يدعم `workflow_dispatch` فقط؛ لا يوجد تشغيل تلقائي عند push أو على جدول. عند تشغيله يدويًا مستقبلًا، سيقوم بتنزيل حزمة Samsung المثبتة من FUS والتحقق منها، ثم استخراجها وبناء ZIP. في وضع `self` يُستورد firmware واحد فقط، لا حزمة A73 ثانية.

الـ Workflow لا ينشر إلى GoFile ولا ينشئ GitHub Release عامة. يمكنه حفظ ZIP كـ Actions artifact في المستودع الخاص لمدة 90 يومًا. لا يُفترض أن يكون هذا artifact رابطًا عامًا.

اسم المخرج المتوقع يبدأ بـ `ZineROM_A52s_OneUI6.1_BinaryB`. الاسم لا يعني أن الروم اختُبر أو أنه صالح للتفليش.

## قائمة التحقق المطلوبة بعد البناء

1. التأكد من هوية الحزمة واسم الموديل، وفحص checksum وسلامة ZIP.
2. فحص محتوى ZIP وmetadata وصور logical partitions: `system`, `product`, وأي قسم آخر يحدده firmware الفعلي؛ لا تُفترض قائمة ثابتة قبل فحص الاستخراج.
3. مراجعة fingerprint وAPI level وbootloader/vendor compatibility وfstab وAVB وSELinux.
4. اختبار التثبيت والإقلاع على SM-A528B فعلي، ثم فحص الشبكة وWi‑Fi وBluetooth والكاميرا والبصمة والتخزين والتشفير وإعادة التشغيل.
5. عدم وصف البناء بأنه مستقر أو نشره للعامة قبل إصلاح أي فشل وتكرار الاختبارات.

## التنبيه بشأن التعديلات

إعداد `a52sxq` في الفرع الأصلي الخاص كان معدًا لبناء A73 One UI 7؛ لذا لا نضمن أن كل patches أو ميزات Live Blur/AI تعمل على A52s One UI 6.1 لمجرد تغيير المصدر. يجب مراجعة كل patch وتجربة البناء ثم الإقلاع؛ لا تُرفع هذه النسخة إلى قناة عامة قبل ذلك.

دليل التثبيت النهائي سيُضاف بعد فحص ZIP واختباره. لا تتبع تعليمات قديمة تطلب تفليش صور منفصلة أو ترتيبًا محددًا لـ `system/product/system_ext` قبل التأكد من مخرجات هذا البناء.
