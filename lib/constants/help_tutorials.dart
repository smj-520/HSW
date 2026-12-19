import 'package:flutter/material.dart';

class HelpTutorialStep {
  const HelpTutorialStep({
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.icon,
  });

  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final IconData icon;
}

class HelpTutorial {
  const HelpTutorial({
    required this.id,
    required this.icon,
    required this.titleEn,
    required this.titleAr,
    required this.summaryEn,
    required this.summaryAr,
    required this.steps,
  });

  final String id;
  final IconData icon;
  final String titleEn;
  final String titleAr;
  final String summaryEn;
  final String summaryAr;
  final List<HelpTutorialStep> steps;
}

const helpTutorials = <HelpTutorial>[
  HelpTutorial(
    id: 'add-expense',
    icon: Icons.remove_circle_outline_rounded,
    titleEn: 'How to Add Expenses',
    titleAr: 'كيف تضيف مصروفًا',
    summaryEn: 'Use + or a category icon. Nothing is saved in this tutorial.',
    summaryAr: 'استخدم + أو أيقونة فئة. هذا الشرح لا يحفظ مصروفًا حقيقيًا.',
    steps: [
      HelpTutorialStep(
        icon: Icons.add,
        titleEn: 'Open Add',
        titleAr: 'افتح الإضافة',
        bodyEn:
            'On Home, tap the center + button on the bottom bar. A sheet opens with Add Expense, Add Income, and Add Saving.',
        bodyAr:
            'من الرئيسية اضغط زر + في وسط الشريط السفلي. تظهر قائمة: إضافة مصروف، إضافة دخل، إضافة ادخار.',
      ),
      HelpTutorialStep(
        icon: Icons.remove,
        titleEn: 'Choose Add Expense',
        titleAr: 'اختر إضافة مصروف',
        bodyEn:
            'Tap Add Expense. The screen title is also Add Expense. You can instead tap a category icon on the Home wheel to add an expense for that category.',
        bodyAr:
            'اضغط إضافة مصروف. عنوان الشاشة أيضًا إضافة مصروف. يمكنك بدلًا من ذلك الضغط على أيقونة فئة في عجلة الرئيسية لإضافة مصروف لتلك الفئة.',
      ),
      HelpTutorialStep(
        icon: Icons.payments_outlined,
        titleEn: 'Enter Amount (OMR)',
        titleAr: 'أدخل المبلغ (ر.ع)',
        bodyEn:
            'Type the amount in Amount (OMR) with 3 decimals, for example 1.500. Invalid amounts are rejected and nothing is saved.',
        bodyAr:
            'اكتب المبلغ في المبلغ (ر.ع) بثلاث خانات عشرية مثل 1.500. المبالغ غير الصحيحة تُرفض ولا يُحفظ شيء.',
      ),
      HelpTutorialStep(
        icon: Icons.category_outlined,
        titleEn: 'Select a category',
        titleAr: 'اختر فئة',
        bodyEn:
            'On Add Expense, Budget category (optional) links the expense to a monthly budget. If you opened the sheet by tapping a Home category, that category is already selected.',
        bodyAr:
            'في إضافة مصروف، فئة الميزانية (اختياري) تربط المصروف بميزانية شهرية. إذا فتحت الورقة بالضغط على فئة في الرئيسية، فالفئة مختارة مسبقًا.',
      ),
      HelpTutorialStep(
        icon: Icons.notes_outlined,
        titleEn: 'Note and date',
        titleAr: 'ملاحظة وتاريخ',
        bodyEn:
            'Add Expense has Note (optional). It does not have a date picker; the expense is saved for today. To pick a date, use the sheet that opens when you tap a category on the Home wheel.',
        bodyAr:
            'إضافة مصروف فيها ملاحظة (اختياري) وليس منتقي تاريخ؛ يُحفظ المصروف لليوم. لاختيار تاريخ استخدم الورقة التي تفتح عند الضغط على فئة في عجلة الرئيسية.',
      ),
      HelpTutorialStep(
        icon: Icons.check_circle_outline,
        titleEn: 'Save',
        titleAr: 'حفظ',
        bodyEn:
            'Tap Add Expense at the bottom to save. This tutorial does not create a real expense. You can undo a just-saved Home expense from the snackbar UNDO action.',
        bodyAr:
            'اضغط إضافة مصروف في الأسفل للحفظ. هذا الشرح لا ينشئ مصروفًا حقيقيًا. يمكن التراجع عن مصروف أُضيف من الرئيسية عبر UNDO في الشريط.',
      ),
    ],
  ),
  HelpTutorial(
    id: 'set-budget',
    icon: Icons.pie_chart_outline_rounded,
    titleEn: 'How to Set Budgets',
    titleAr: 'كيف تضبط الميزانية',
    summaryEn: 'Budget on Home or long-press a category. Guidance only.',
    summaryAr: 'الميزانية من الرئيسية أو ضغط مطوّل على فئة. شرح فقط.',
    steps: [
      HelpTutorialStep(
        icon: Icons.account_balance_wallet_outlined,
        titleEn: 'Open Budget',
        titleAr: 'افتح الميزانية',
        bodyEn:
            'On Home tap the green Budget button, or long-press a category on the wheel. Both open the real Budget tools. You need income first if the app shows Add income.',
        bodyAr:
            'من الرئيسية اضغط زر الميزانية الأخضر، أو اضغط فئة مطولًا على العجلة. تحتاج دخلًا أولًا إذا ظهر إضافة دخل.',
      ),
      HelpTutorialStep(
        icon: Icons.grid_view_outlined,
        titleEn: 'Select a category',
        titleAr: 'اختر فئة',
        bodyEn:
            'On the Budget page tap Add Budget, then pick a category. From Home, long-press the category icon you want (Laundry, Food, and so on).',
        bodyAr:
            'في صفحة الميزانية اضغط إضافة ميزانية ثم اختر الفئة. من الرئيسية اضغط مطولًا على أيقونة الفئة (غسيل، طعام، وغيرها).',
      ),
      HelpTutorialStep(
        icon: Icons.payments_outlined,
        titleEn: 'Enter the monthly amount',
        titleAr: 'أدخل المبلغ الشهري',
        bodyEn:
            'Enter the limit in Amount (OMR) with 3 decimals. The app will not save a budget above what you can allocate from income and remaining balance.',
        bodyAr:
            'أدخل الحد في المبلغ (ر.ع) بثلاث خانات عشرية. لن تُحفظ ميزانية أكبر مما يمكن تخصيصه من الدخل والرصيد المتبقي.',
      ),
      HelpTutorialStep(
        icon: Icons.save_outlined,
        titleEn: 'Save the budget',
        titleAr: 'احفظ الميزانية',
        bodyEn:
            'On Add Budget tap Save Budget. On the Home category sheet tap Save budget. This tutorial does not save a real budget.',
        bodyAr:
            'في إضافة ميزانية اضغط حفظ الميزانية. في ورقة فئة الرئيسية اضغط حفظ الميزانية. هذا الشرح لا يحفظ ميزانية حقيقية.',
      ),
      HelpTutorialStep(
        icon: Icons.donut_large_outlined,
        titleEn: 'Watch spending vs the limit',
        titleAr: 'تابع الصرف مقابل الحد',
        bodyEn:
            'The Home donut and Budget cards show used of the limit. When spending reaches or exceeds the monthly budget you get an in-app warning and a Budget limit reached or Budget exceeded notification.',
        bodyAr:
            'الدونات في الرئيسية وبطاقات الميزانية تعرض المستخدم من الحد. عند بلوغ الميزانية الشهرية أو تجاوزها يظهر تنبيه وإشعار تم بلوغ حد الميزانية أو تم تجاوز الميزانية.',
      ),
    ],
  ),
  HelpTutorial(
    id: 'view-bills',
    icon: Icons.receipt_long_outlined,
    titleEn: 'How to View Bills',
    titleAr: 'كيف تعرض الفواتير',
    summaryEn: 'Bills Reminder, View All, Unpaid and Paid. Read-only guide.',
    summaryAr: 'تذكير الفواتير، عرض الكل، غير مدفوعة ومدفوعة. دليل للقراءة.',
    steps: [
      HelpTutorialStep(
        icon: Icons.home_outlined,
        titleEn: 'Open Bills',
        titleAr: 'افتح الفواتير',
        bodyEn:
            'On Home, under Bills Reminder, tap View All >. You can also tap Add Bill on that card or on the Bills page.',
        bodyAr:
            'من الرئيسية تحت تذكير الفواتير اضغط عرض الكل. يمكنك أيضًا الضغط على إضافة فاتورة من البطاقة أو من صفحة الفواتير.',
      ),
      HelpTutorialStep(
        icon: Icons.list_alt_outlined,
        titleEn: 'See your bills',
        titleAr: 'شاهد فواتيرك',
        bodyEn:
            'The Bills page lists each bill name with its amount in OMR and due date. Use Unpaid and Paid at the top to switch lists.',
        bodyAr:
            'تعرض صفحة الفواتير اسم كل فاتورة ومبلغها بالريال وتاريخ الاستحقاق. استخدم غير مدفوعة ومدفوعة للتبديل.',
      ),
      HelpTutorialStep(
        icon: Icons.event_outlined,
        titleEn: 'Amount and due date',
        titleAr: 'المبلغ وتاريخ الاستحقاق',
        bodyEn:
            'Each card shows the bill amount and when it is due. Colored labels include Overdue, Today, Tomorrow, and in N days.',
        bodyAr:
            'كل بطاقة تعرض المبلغ وموعد الاستحقاق. الملصقات: متأخر، اليوم، غدًا، وخلال N أيام.',
      ),
      HelpTutorialStep(
        icon: Icons.flag_outlined,
        titleEn: 'Paid, pending, overdue',
        titleAr: 'مدفوعة، معلّقة، متأخرة',
        bodyEn:
            'Unpaid bills are pending until you tap Mark Paid (only if your available balance covers the amount). Overdue means the due date has passed and it is still unpaid. Paid bills appear under Paid with Paid on the payment date.',
        bodyAr:
            'الفواتير غير المدفوعة معلّقة حتى تضغط تعليم كمدفوعة (فقط إذا كان الرصيد يكفي). متأخر تعني أن تاريخ الاستحقاق مضى وما زالت غير مدفوعة. المدفوعة تظهر تحت مدفوعة مع دُفعت في تاريخ الدفع.',
      ),
    ],
  ),
  HelpTutorial(
    id: 'notifications',
    icon: Icons.notifications_outlined,
    titleEn: 'How to Manage Notifications',
    titleAr: 'كيف تدير الإشعارات',
    summaryEn: 'Bell, alerts, and Notification Settings. No alerts are sent here.',
    summaryAr: 'الجرس والتنبيهات وإعدادات الإشعارات. لا تُرسل تنبيهات من هنا.',
    steps: [
      HelpTutorialStep(
        icon: Icons.notifications_none_rounded,
        titleEn: 'Open Notifications',
        titleAr: 'افتح الإشعارات',
        bodyEn:
            'On Home, tap the bell at the top right next to Hi, [name]. A red count appears when there are unread items. That opens the Notifications page.',
        bodyAr:
            'من الرئيسية اضغط الجرس أعلى اليمين بجانب مرحبًا. يظهر عدد أحمر عند وجود غير مقروء. يفتح ذلك صفحة الإشعارات.',
      ),
      HelpTutorialStep(
        icon: Icons.inbox_outlined,
        titleEn: 'Read the list',
        titleAr: 'اقرأ القائمة',
        bodyEn:
            'Each row shows a title, short message, and date/time. Unread items are highlighted. Opening the page marks them read. Temporary banners at the top of the app disappear after a few seconds but stay in this list.',
        bodyAr:
            'كل صف يعرض عنوانًا ورسالة قصيرة وتاريخًا ووقتًا. غير المقروء مميّز. فتح الصفحة يعلّمها مقروءة. البانر المؤقت في أعلى التطبيق يختفي بعد ثوانٍ ويبقى في هذه القائمة.',
      ),
      HelpTutorialStep(
        icon: Icons.account_balance_wallet_outlined,
        titleEn: 'Low balance alerts',
        titleAr: 'تنبيهات الرصيد المنخفض',
        bodyEn:
            'You get Low balance when available money is at or below your threshold. Set the amount in Settings → More → Low balance alert.',
        bodyAr:
            'يظهر رصيد منخفض عندما يصل المال المتاح إلى حدك أو دونه. اضبط المبلغ من الإعدادات ← المزيد ← تنبيه الرصيد المنخفض.',
      ),
      HelpTutorialStep(
        icon: Icons.pie_chart_outline_rounded,
        titleEn: 'Budget limit alerts',
        titleAr: 'تنبيهات حد الميزانية',
        bodyEn:
            'When a category reaches or exceeds its monthly budget you see Budget limit reached or Budget exceeded, with the category name and amounts.',
        bodyAr:
            'عندما تبلغ فئة ميزانيتها الشهرية أو تتجاوزها يظهر تم بلوغ حد الميزانية أو تم تجاوز الميزانية مع اسم الفئة والمبالغ.',
      ),
      HelpTutorialStep(
        icon: Icons.event_outlined,
        titleEn: 'Bill due reminders',
        titleAr: 'تذكيرات استحقاق الفواتير',
        bodyEn:
            'Unpaid bills due within 7 days show as Bill due soon. Past-due unpaid bills show Overdue bill. The device can also remind you the day before and on the due date at 09:00.',
        bodyAr:
            'الفواتير غير المدفوعة خلال 7 أيام تظهر كفاتورة قريبة الاستحقاق. المتأخرة تظهر فاتورة متأخرة. يمكن للجهاز التذكير قبل الموعد بيوم وفي يوم الاستحقاق الساعة 09:00.',
      ),
      HelpTutorialStep(
        icon: Icons.tune_rounded,
        titleEn: 'Notification Settings',
        titleAr: 'إعدادات الإشعارات',
        bodyEn:
            'Open Settings → Notification Settings. Enable Notifications turns all app alerts on or off. Notification sounds controls the banner sound. If the device permission is denied, the app asks you to enable it in system settings.',
        bodyAr:
            'افتح الإعدادات ← إعدادات الإشعارات. تفعيل الإشعارات يشغّل أو يوقف كل تنبيهات التطبيق. أصوات الإشعارات تتحكم بصوت البانر. إذا رُفض إذن الجهاز يطلب منك تفعيله من إعدادات النظام.',
      ),
    ],
  ),
];
