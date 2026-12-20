class S {
  final bool ar;
  const S(this.ar);

  String t(String a, String e) => ar ? a : e;

  String get branch => t('المعادي · فرع النادي', 'Maadi · Club branch');
  String get frontDesk => t('الاستقبال · وضع الموظف', 'Front desk · Staff mode');
  String get home => t('الرئيسية', 'Home');
  String get myCode => t('كودي', 'My code');
  String get plan => t('اشتراكي', 'Plan');
  String get me => t('بياناتي', 'Me');
  String get scan => t('الماسح', 'Scanner');
  String get inside => t('جوه الجيم', 'Inside');
  String get members => t('الأعضاء', 'Members');
  String get gymNow => t('الجيم دلوقتي', 'The gym right now');
  String get ofCapacity => t('من السعة', 'of capacity');
  String get live => t('مباشر', 'Live');
  String get busyLow => t('هادي دلوقتي', 'Quiet right now');
  String get busyMid => t('زحمة متوسطة', 'Moderately busy');
  String get busyHigh => t('زحمة', 'Busy');
  String insideCount(int a, int c) => ar ? '\u2066$a\u2069 أعضاء جوه من \u2066$c\u2069' : '$a of $c inside';
  String get equipmentFree => t('فيه مكان على الأجهزة.', 'Equipment is free.');
  String get busiestToday => t('أزحم وقت النهارده', 'Busiest today');
  String get quietestToday => t('أهدى وقت النهارده', 'Quietest today');
  String get showMyCode => t('اعرض كودك', 'Show my code');
  String get leftOnPlan => t('اشتراكك فاضل فيه', 'Left on your plan');
  String days(int n) => ar ? '\u2066$n\u2069 يوم' : '$n days';
  String get lastVisit => t('آخر زيارة', 'Last visit');
  String get remainingOnPlan => t('متبقي في الاشتراك', 'Left on plan');
  String get remainingShort => t('متبقي', 'Left');
  String get neverVisited => t('لسه مجاش', 'Not yet');
  String get changedPhone => t('غيّرت الموبايل؟ امسح كود الاستقبال', 'Changed your phone? Scan the front-desk code');
  String get yourCode => t('كودك', 'Your code');
  String get member => t('عضو رقم', 'Member');
  String get codeRefreshes => t('الكود بيتجدد بعد', 'Code refreshes in');
  String get seconds => t('ثانية', 's');
  String get codeHint => t('الكود بيتغير كل دقيقة، فمينفعش حد يستخدمه من بعيد. لو الموبايل فصل، الموظف بيسجلك من اسمك أو رقمك.', 'The code changes every minute, so it cannot be used from a distance. If your phone fails, staff can check you in by name or number.');
  String get yourPlan => t('اشتراكك', 'Your plan');
  String get active => t('ساري', 'Active');
  String get expired => t('منتهي', 'Expired');
  String get planLabel => t('الباقة', 'Plan');
  String months(int n) => ar ? 'باقة \u2066$n\u2069 شهور' : '$n-month plan';
  String get startsOn => t('بدأ', 'Started');
  String get endsOn => t('ينتهي', 'Ends');
  String get visitsThisMonth => t('زيارات الشهر ده', 'Visits this month');
  String get renewal => t('التجديد', 'Renewal');
  String get myData => t('بياناتك وسعراتك', 'Your data and calories');
  String get weight => t('الوزن', 'Weight');
  String get height => t('الطول', 'Height');
  String get age => t('السن', 'Age');
  String get goal => t('الهدف', 'Goal');
  String get activity => t('النشاط', 'Activity');
  String get dailyTarget => t('هدفك اليومي', 'Daily target');
  String get kcalDay => t('سعرة في اليوم', 'kcal a day');
  String get bmr => t('الحرق الأساسي (Mifflin-St Jeor)', 'Base burn (Mifflin-St Jeor)');
  String get withActivity => t('× معامل النشاط', '× activity factor');
  String get forGoal => t('لهدف', 'for goal');
  String get calcNote => t('ده تقدير بيتحسب من وزنك وطولك وسنك ونشاطك.', 'This estimate comes from your weight, height, age and activity.');
  String get lose => t('تنشيف', 'Cut');
  String get maintain => t('ثبات', 'Maintain');
  String get gain => t('تضخيم', 'Bulk');
  String get light => t('خفيف · ٣ أيام أسبوعياً', 'Light · 3 days a week');
  String get busiestTitle => t('أزحم الأوقات', 'Busiest times');
  String get scanHint => t('صوّب كود العضو جوه الإطار', "Hold the member's code inside the frame");
  String get enterCode => t('إدخال الكود يدوي', 'Enter the code');
  String get checkIn => t('تسجيل دخول', 'Check in');
  String get checkOut => t('تسجيل خروج', 'Check out');
  String get cancelBtn => t('إلغاء', 'Cancel');
  String get codeWrong => t('الكود مش صح أو انتهت مدته', 'Wrong code, or it has expired');
  String get insideNow => t('داخلين دلوقتي', 'Inside right now');
  String memberCount(int n) => t('$n عضو', '$n members');
  String inFor(String d) => t('من $d', 'for $d');
  String get noOneInside => t('مفيش حد جوه دلوقتي', 'Nobody inside right now');
  String get searchHint => t('دوّر بالاسم أو الموبايل', 'Search by name or phone');
  String get newMember => t('عضو جديد', 'New member');
  String get name => t('الاسم', 'Name');
  String get mobile => t('الموبايل', 'Mobile');
  String get createAccount => t('إنشاء الحساب وكود الدخول', 'Create account and entry code');
  String get pairTitle => t('خطوة الربط', 'Pairing step');
  String get pairInstr => t('على موبايل العضو: افتح التطبيق، اختار أول مرة، بعدين امسح كود الاستقبال.', "On the member's phone: open the app, tap First time, then Scan with the camera.");
  String get pairScanTitle => t('امسح بالكاميرا', 'Scan with the camera');
  String get pairGalleryTitle => t('اختار صورة من المعرض', 'Choose a photo from the gallery');
  String get pairGallerySub => t('صوّر الكود واختار الصورة', 'Photograph the code');
  String get pairCodeAction => t('كود الربط', 'Pairing code');
  String get pairLoading => t('بنجيب الكود...', 'Getting the code...');
  String get pairLoadFailed => t('مش عارفين نجيب الكود. اتأكد من النت وجرب تاني.', 'Could not get the code. Check the connection and try again.');
  String get retryWord => t('جرب تاني', 'Try again');

  // ---- one message per thing that can go wrong on a form ----
  String get errCodeEmpty => t('اكتب كود العضو', 'Type the member code');
  String get errCodeNotFound => t('الكود ده مش موجود. راجع الاستقبال.', 'No member has that code. Check with reception.');
  String get errPhoneEmpty => t('اكتب رقم الموبايل', 'Type the mobile number');
  String get errPhoneFormat => t('رقم الموبايل لازم 11 رقم ويبدأ بـ 01', 'The number must be 11 digits and start with 01');
  String get errPhoneMismatch => t('الرقم ده مش مطابق للكود. اكتب نفس الرقم اللي عند الاستقبال.', 'That number does not match the code. Use the number reception has.');
  String get errPassEmpty => t('اكتب كلمة السر', 'Type the password');
  String get errPassShort => t('كلمة السر 6 حروف على الأقل', 'The password needs at least 6 characters');
  String get errAlreadyActivated => t('الكود ده اتفعّل قبل كده. سجّل الدخول بالموبايل وكلمة السر.', 'That code is already activated. Sign in with the number and password.');
  String get errBadCreds => t('الرقم أو كلمة السر غلط', 'Wrong number or password');
  String get errNoAccount => t('مفيش حساب بالرقم ده. جرّب «أول مرة».', 'No account with that number. Try First time.');
  String get errNetwork => t('مفيش نت. جرب تاني.', 'No connection. Try again.');
  String get errNameEmpty => t('اكتب اسم العضو', 'Type the member name');
  String get errPhoneTaken => t('الرقم ده مستخدم لعضو تاني', 'That number is already used by another member');
  String get errUserEmpty => t('اكتب اسم المستخدم', 'Type the username');
  String get errUserShort => t('اسم المستخدم 3 حروف على الأقل', 'The username needs at least 3 characters');
  String get errConfirm => t('تأكيد كلمة السر مش زيها', 'The two passwords do not match');
  String get errAlreadyRegistered => t('فيه حساب بالفعل. سجّل الدخول بيه.', 'An account already exists. Sign in with it.');

  String get pairTypeInstead => t('مش لازم تصوّر: تقدر تكتب الكود والموبايل في شاشة الدخول.', 'No camera needed: the member can type this code and their number on the sign-in screen.');
  String get pairCodeLabel => t('كود العضو', 'Member code');
  String get pairPhoneLabel => t('الموبايل', 'Mobile');
  String get pairBadImage => t('الصورة دي مفيهاش كود استقبال واضح. جرّب صورة تانية.', 'That photo has no clear desk code in it. Try another one.');
  String get pairPickFailed => t('مش عارفين نفتح الصور. جرّب تاني.', 'Could not open the photos. Try again.');
  String get pairScanSub => t('الكاميرا بتفتح على طول', 'Opens right away');
  String get orTypeCode => t('أو اكتب الكود', 'Or type the code');
  String get pairNoCode => t('الكود لسه مش جاهز. اقفل الشيت وجرب تاني.', 'The code is not ready yet. Close this and try again.');
  String get done => t('تمام', 'Done');
  String get pairMine => t('أول مرة على الموبايل ده', 'First time on this phone');
  String get pairMineHint => t('صوّب على كود شاشة الاستقبال', 'Point at the code on the front-desk screen');
  String get pairSteps => t('١. الموظف بيعمل حسابك ويكتب اسمك.  ٢. بيطلع كود مربع على شاشته، صوّره من هنا.  ٣. بعد كده كودك شغال من غير نت.', '1. Staff create your account and type your name.  2. A square code appears on their screen, scan it here.  3. Then your code works with no internet.');
  String get settings => t('الإعدادات', 'Settings');
  String get sessionLength => t('مدة التمرين', 'Session length');
  String get minutes => t('دقيقة', 'min');
  String get staffMode => t('وضع الموظف', 'Staff mode');
  String get memberMode => t('وضع العضو', 'Member mode');
  String get language => t('اللغة', 'Language');
  String get capacity => t('السعة', 'Capacity');

  String renewDone(int m) => t('اتجدد $m شهور', 'Renewed for $m months');
  String get staffSignIn => t('دخول الاستاف', 'Staff sign-in');
  String get enterPin => t('اكتب كود الاستاف', 'Enter the staff PIN');
  String get setPin => t('اعمل كود للاستاف (٤ أرقام)', 'Set a staff PIN (4 digits)');
  String get wrongPin => t('الكود غلط', 'Wrong PIN');
  String get pinSaved => t('الكود اتسجل', 'PIN saved');
  String get leaveStaff => t('خروج من الاستاف', 'Leave staff mode');
  String get renewHint => t('التجديد بيبدأ من آخر يوم في الاشتراك لو لسه ساري.', 'Renewal starts from the current end date while the plan is still active.');
  String get since => t('داخل من', 'Inside for');

  String get cancelPlan => t('إلغاء الاشتراك', 'Cancel subscription');
  String get cancelReason => t('سبب الإلغاء', 'Reason');
  String get cancelNote => t('اكتب السبب', 'Write the reason');
  String get cancelConfirm => t('تأكيد الإلغاء', 'Confirm cancellation');
  String get cancelDone => t('الاشتراك اتلغى', 'Subscription cancelled');
  String cancelReasonLabel(String r) {
    switch (r) {
      case 'travel':
        return t('سافر', 'Travelled');
      case 'busy':
        return t('مشغول', 'No time');
      case 'price':
        return t('السعر غالي', 'Too expensive');
      case 'relocated':
        return t('نقل سكن', 'Moved away');
      case 'injury':
        return t('إصابة', 'Injury');
      case 'unsatisfied':
        return t('مش عاجبه المكان', 'Not satisfied');
      default:
        return t('سبب تاني', 'Other');
    }
  }

  String get renewNow => t('تجديد الاشتراك', 'Renew the plan');
  String until(DateTime d) => t('لحد ${d.day}/${d.month}/${d.year}', 'until ${d.day}/${d.month}/${d.year}');
  String confirmRenew(int m) => t('أكّد التجديد $m شهور', 'Confirm $m months');

  String get onboardTitle => t('بياناتك في 30 ثانية', 'Your numbers in 30 seconds');
  String get onboardBody => t('الوزن والطول والسن والهدف، وعليهم نحسبلك سعراتك اليومية.', 'Weight, height, age and goal, and we work out your daily calories from them.');
  String get saveAndStart => t('احسب سعراتي', 'Work out my calories');
  String get saving => t('بيحسب...', 'Working it out...');
  String get fillAll => t('كمّل الأرقام كلها', 'Fill in all three numbers');

  String get authTagline => t('ادخل بحسابك وشوف الجيم دلوقتي.', 'Sign in and see the gym right now.');
  String get authLogin => t('دخول', 'Sign in');
  String get authFirstTime => t('أول مرة', 'First time');
  String get authActivate => t('فعّل حسابك', 'Activate my account');
  String get authWorking => t('لحظة...', 'One moment...');
  String get authFill => t('كمّل البيانات، وكلمة السر 6 حروف على الأقل.', 'Fill everything in; the password is at least 6 characters.');
  String get authLoginHint => t('دخلت قبل كده؟ رقم موبايلك وكلمة السر اللي عملتها.', 'Been here before? Your phone number and the password you set.');
  String get authFirstTimeHint => t('الكود اللي الاستاف بيديهولك أول ما تعمل حساب في الجيم، وبعده تحدد كلمة سر.', 'The code reception gives you when your account is created, then you choose a password.');
  String get memberCode => t('كود العضو', 'Member code');
  String get password => t('كلمة السر', 'Password');
  String authError(String code) {
    switch (code) {
      case 'not_found':
        return t('مفيش حساب بالبيانات دي.', 'No account matches that.');
      case 'bad_password':
        return t('كلمة السر غلط.', 'Wrong password.');
      case 'phone_mismatch':
        return t('الرقم مش مطابق للكود.', 'That number does not match the code.');
      case 'weak_password':
        return t('كلمة السر قصيرة، 6 حروف على الأقل.', 'Password too short, 6 characters at least.');
      case 'network':
        return t('مفيش نت. جرب تاني.', 'No connection. Try again.');
      default:
        return t('حصلت مشكلة، جرب تاني.', 'Something went wrong, try again.');
    }
  }

  String get logout => t('تسجيل خروج', 'Sign out');

  String get bestValue => t('أوفر', 'Best value');
  String get confirmWord => t('تأكيد', 'Confirm');
  String confirmRenewTitle(int m) => t('تجديد $m شهور؟', 'Renew for $m months?');

  String get cancelSure => t('هيتقفل الاشتراك النهاردة، متأكد؟', 'The plan ends today. Are you sure?');

  // ---- start screen and the two sign-in sides ----
  String get startTagline => t('كودك، اشتراكك، والجيم دلوقتي.', 'Your code, your plan, the gym right now.');
  String get startWho => t('مين اللي بيدخل؟', 'Who is signing in?');
  String get gymOwner => t('صاحب الجيم', 'Gym owner');
  String get gymOwnerHint => t('الاستقبال والأعضاء والتجديد.', 'Front desk, members and renewals.');
  String get memberRole => t('عضو', 'Member');
  String get memberHint => t('كودك واشتراكك وسعراتك.', 'Your code, plan and calories.');
  String get backToStart => t('رجوع', 'Back');

  String get ownerSignInTitle => t('دخول صاحب الجيم', 'Gym owner sign-in');
  String get ownerSignUpTitle => t('حساب صاحب الجيم', 'Gym owner account');
  String get ownerFirstTimeHint => t('أول مرة: اختار اسم مستخدم وكلمة سر. الحساب محفوظ على السيرفر، فيشتغل من أي موبايل.', 'First time: choose a username and password. The account lives on the server, so it works from any phone.');
  String get ownerSignInHint => t('اسم المستخدم وكلمة السر اللي عملتهم أول مرة.', 'The username and password you set the first time.');
  String get username => t('اسم المستخدم', 'Username');
  String get confirmPassword => t('تأكيد كلمة السر', 'Confirm password');
  String get ownerCreate => t('اعمل الحساب', 'Create account');
  String get ownerGoSignUp => t('أول مرة على الجيم؟ اعمل حساب', 'First time here? Create the account');
  String get ownerGoSignIn => t('عندك حساب؟ سجّل الدخول', 'Already have an account? Sign in');
  String get ownerPinTitle => t('كود الاستاف', 'Staff PIN');
  String get ownerPinHint => t('ده الكود اللي الاستقبال بيدخل بيه. متغيروش غير لو حد شافه.', 'The code reception uses at the desk.');
  String get switchAccount => t('تبديل الحساب', 'Switch account');
  String get more => t('المزيد', 'More');
  String get staffPinTitle => t('دخول الموظفين', 'Staff sign-in');
  String get staffPinSubtitle => t('أدخل كود الموظف المكوّن من ٤ أرقام', 'Enter the 4-digit staff code');
  String get staffPinWrong => t('الكود غلط، جرب تاني', 'Wrong code, try again');
  String get staffEntry => t('دخول الاستاف بكود الموظف', 'Staff sign-in with the desk code');
  String get backToMembers => t('العودة إلى دخول الأعضاء', 'Back to member sign-in');
  String get appVersion => t('الإصدار', 'Version');
  String get passwordMismatch => t('كلمة السر وتأكيدها مش زي بعض.', 'The two passwords do not match.');
  String get memberSignInTitle => t('دخول العضو', 'Member sign-in');
  String get signedInAs => t('داخل باسم', 'Signed in as');

  // ---- reception home (the desk's landing screen) ----
  String get greetTeam => t('مرحباً، فريق العمل', 'Welcome, team');
  String get receptionBoard => t('لوحة إدارة النادي', 'Club management board');
  String get crowdNow => t('نسبة الزحمة الآن', 'Crowd right now');
  String get insideClub => t('عضو داخل النادي', 'members inside the club');
  String get tileScan => t('ماسح الكود', 'Code scanner');
  String get tileMembers => t('إدارة الأعضاء', 'Manage members');
  String get tileAdd => t('إضافة عضو', 'Add member');
  String get inOutLog => t('حالة الدخول والخروج', 'Check-in and check-out');
  String get inShort => t('دخول', 'In');
  String get outShort => t('خروج', 'Out');
  String get feedEmpty => t('مفيش حركة لسه', 'No movement yet');
  String get refreshNow => t('تحديث', 'Refresh');

  /// Desk clock as the list shows it: 06:28 م / 06:28 PM.
  String clock(DateTime d) {
    final h24 = d.hour;
    final hh = (h24 % 12 == 0 ? 12 : h24 % 12).toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final mark = h24 >= 12 ? t('م', 'PM') : t('ص', 'AM');
    // isolate the digits so Arabic right-to-left text keeps the time together
    return ar ? '$mark \u2066$hh:$mm\u2069' : '$hh:$mm $mark';
  }

  String ownerError(String code) {
    switch (code) {
      case 'already_registered':
        return t('فيه حساب صاحب جيم بالفعل. سجّل الدخول بيه.', 'The owner account already exists. Sign in with it.');
      case 'bad_credentials':
        return t('اسم المستخدم أو كلمة السر غلط.', 'Wrong username or password.');
      case 'bad_username':
        return t('اسم المستخدم قصير، ٣ حروف على الأقل.', 'Username too short, 3 characters at least.');
      case 'weak_password':
        return t('كلمة السر قصيرة، ٦ حروف على الأقل.', 'Password too short, 6 characters at least.');
      case 'network':
        return t('مفيش نت. جرب تاني.', 'No connection. Try again.');
      default:
        return t('حصلت مشكلة، جرب تاني.', 'Something went wrong, try again.');
    }
  }
}
