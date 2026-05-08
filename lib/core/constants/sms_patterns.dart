/// SMS patterns for parsing bank transaction messages.
/// Covers major Indian banks and payment platforms.
class SmsPatterns {
  // Amount patterns
  static final List<RegExp> amountPatterns = [
    // Rs. 1,234.56 or Rs 1234.56
    RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
    // 1,234.56 debited/credited
    RegExp(r'([\d,]+\.?\d*)\s*(?:Rs\.?|INR|₹)', caseSensitive: false),
    // Amount: 1234.56
    RegExp(r'amount\s*:?\s*(?:Rs\.?|INR|₹)?\s*([\d,]+\.?\d*)',
        caseSensitive: false),
  ];

  // ── Transfer / CC bill payment indicators ─────────────────────────────────
  // These must be checked BEFORE debit/credit to avoid misclassification.
  //
  // Covers two scenarios that should both be Transfer, not Expense/Income:
  //   1. Bank account debited for credit card bill payment
  //   2. Credit card account credited (limit restored) after payment received
  static final List<RegExp> transferPatterns = [
    // Bank side: money going to credit card
    RegExp(
      r'(?:credit\s*card|cc)\s*(?:bill|payment|outstanding|due|amt)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:paid|payment)\s+(?:to|for|towards)\s+(?:\w+\s+)?credit\s*card',
      caseSensitive: false,
    ),
    RegExp(
      r'bill\s*pay(?:ment)?\s+(?:for\s+)?(?:\w+\s+)?(?:credit\s*card|cc)',
      caseSensitive: false,
    ),
    // Credit card side: limit restored / payment received on card
    RegExp(
      r'(?:payment\s+(?:received|processed)|amount\s+received).{0,40}(?:credit\s*card|cc\s*a/c)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:credit\s*(?:limit|available)).{0,30}(?:restored|updated|increased|added)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:min(?:imum)?\s*due|total\s*due|payment\s*due).{0,60}(?:credit\s*card|cc)',
      caseSensitive: false,
    ),
    // Generic inter-account transfer
    RegExp(
      r'(?:fund\s*transfer|a/c\s*transfer|internal\s*transfer|own\s*account)',
      caseSensitive: false,
    ),
    RegExp(
      r'transferred\s+(?:to|from)\s+(?:a/c|account|card)',
      caseSensitive: false,
    ),
  ];

  // Debit indicators
  static final List<RegExp> debitPatterns = [
    RegExp(
        r'debited|debit|spent|paid|payment|purchase|withdrawn|withdrawal|dr\b',
        caseSensitive: false),
    RegExp(r'a/c.*debited|debited.*a/c', caseSensitive: false),
  ];

  // Credit indicators
  static final List<RegExp> creditPatterns = [
    RegExp(r'credited|credit|received|deposited|refund|cashback|cr\b',
        caseSensitive: false),
    RegExp(r'a/c.*credited|credited.*a/c', caseSensitive: false),
  ];

  // Account number patterns
  static final List<RegExp> accountPatterns = [
    RegExp(r'a/c\s*[xX\*]+(\d{4,6})', caseSensitive: false),
    RegExp(r'account\s*[xX\*]+(\d{4,6})', caseSensitive: false),
    RegExp(r'card\s*[xX\*]+(\d{4})', caseSensitive: false),
    RegExp(r'[xX\*]{4,}(\d{4})', caseSensitive: false),
    RegExp(r'ending\s*(?:with|in)\s*(\d{4})', caseSensitive: false),
  ];

  // Merchant / recipient patterns
  static final List<RegExp> merchantPatterns = [
    RegExp(r'(?:at|to|from|for)\s+([A-Z][A-Z0-9\s\-&\.]{2,30})(?:\s|$|\.)',
        caseSensitive: false),
    RegExp(r'VPA\s+([\w\.\-@]+)', caseSensitive: false),
    RegExp(r'UPI[:/]\s*([\w\s\-&]+?)(?:\s+INR|\s+Rs|\s+on|\s*$)',
        caseSensitive: false),
    RegExp(r'Info:\s*([^\n]+)', caseSensitive: false),
    RegExp(r'merchant\s*:?\s*([^\n,]+)', caseSensitive: false),
    RegExp(r'Txn:\s*([^\n,]+)', caseSensitive: false),
  ];

  // Balance patterns
  static final List<RegExp> balancePatterns = [
    RegExp(r'(?:avl|available|bal|balance)\.?\s*(?:bal|balance)?\.?\s*(?:Rs\.?|INR|₹)?\s*([\d,]+\.?\d*)',
        caseSensitive: false),
    RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)\s*(?:is\s+your\s+)?(?:avl|available|bal|balance)',
        caseSensitive: false),
  ];

  // Bank sender IDs to recognize
  static const List<String> bankSenderIds = [
    // SBI
    'SBIINB', 'SBICRD', 'ICICIB', 'HDFCBK', 'AXISBK', 'KOTAKB',
    'PNBSMS', 'BOIIND', 'CANBNK', 'CENTBK', 'IDBIBK', 'RBLBNK',
    'INDBNK', 'YESBAK', 'SCBANK', 'CITIBK', 'HSBCIN', 'DBSBNK',
    // Payments
    'PAYTMB', 'PHONEPE', 'GPAYNT', 'AMAZON', 'FREECHARGE',
    // UPI generic
    'UPITRX', 'BHIMUPI',
    // Credit cards
    'AMEXIN', 'BAJAFC', 'CITIBK',
  ];

  // Category keyword rules — maps keywords to category names
  static const Map<String, List<String>> categoryKeywords = {
    'Food & Dining': [
      'swiggy', 'zomato', 'domino', 'pizza', 'burger', 'restaurant',
      'cafe', 'coffee', 'starbucks', 'mcdonald', 'kfc', 'subway',
      'dunkin', 'hotel', 'dining', 'biryani', 'food', 'eatery',
      'dineout', 'eat', 'meal', 'lunch', 'dinner', 'breakfast'
    ],
    'Shopping': [
      'amazon', 'flipkart', 'myntra', 'ajio', 'meesho', 'nykaa',
      'snapdeal', 'bigbasket', 'blinkit', 'zepto', 'instamart',
      'mall', 'shoppin', 'retail', 'store', 'mart', 'bazaar',
      'lifestyle', 'westside', 'zara', 'h&m', 'decathlon'
    ],
    'Transport': [
      'uber', 'ola', 'rapido', 'metro', 'bus', 'auto', 'cab',
      'taxi', 'irctc', 'train', 'railway', 'rideshare', 'shuttle',
      'yulu', 'bounce', 'bike', 'rickshaw'
    ],
    'Fuel': [
      'petrol', 'diesel', 'fuel', 'hp petro', 'bharat petro',
      'indian oil', 'ioc', 'hpcl', 'bpcl', 'fuel station', 'pump'
    ],
    'Utilities': [
      'electricity', 'electric', 'bescom', 'tata power', 'adani electric',
      'water bill', 'gas bill', 'mahanagar gas', 'indraprastha gas',
      'broadband', 'wifi', 'internet', 'airtel', 'jio', 'vi ', 'vodafone',
      'bsnl', 'recharge', 'mobile bill', 'postpaid', 'ott', 'hotstar',
      'netflix', 'prime video', 'spotify', 'youtube premium'
    ],
    'Entertainment': [
      'bookmyshow', 'pvr', 'inox', 'cinepolis', 'movie', 'cinema',
      'concert', 'event', 'gaming', 'steam', 'playstation', 'xbox',
      'netflix', 'hotstar', 'prime', 'disney', 'spotify', 'youtube'
    ],
    'Health': [
      'pharmacy', 'medical', 'hospital', 'clinic', 'doctor', 'medicine',
      'apollo', 'netmeds', 'pharmeasy', 'healthkart', '1mg', 'lab',
      'diagnostics', 'health', 'wellness', 'gym', 'fitness', 'cult.fit'
    ],
    'Groceries': [
      'bigbasket', 'grofer', 'blinkit', 'zepto', 'swiggy instamart',
      'reliance fresh', 'more supermarket', 'dmart', 'spencer', 'grocer',
      'vegetable', 'fruit', 'milk', 'dairy', 'kirana', 'grocery'
    ],
    'Education': [
      'school', 'college', 'university', 'institute', 'course', 'udemy',
      'coursera', 'byju', 'vedantu', 'unacademy', 'fee', 'tuition',
      'book', 'stationery', 'exam'
    ],
    'Travel': [
      'makeMyTrip', 'goibibo', 'cleartrip', 'yatra', 'easemytrip',
      'airasia', 'indigo', 'spicejet', 'vistara', 'air india',
      'hotel', 'oyo', 'treebo', 'fabhotel', 'flight', 'airlines',
      'travel', 'trip', 'holiday', 'tour', 'vacation'
    ],
    'EMI': [
      'emi', 'loan', 'bajaj finserv', 'hdfc loan', 'icici loan',
      'sbi loan', 'kotak loan', 'equated monthly', 'instalment', 'installment',
      'repayment', 'home loan', 'car loan', 'personal loan'
    ],
    'Investment': [
      'zerodha', 'groww', 'upstox', 'coin', 'paytm money', 'navi',
      'mutual fund', 'mf', 'sip', 'nps', 'ppf', 'fd', 'fixed deposit',
      'stock', 'share', 'demat', 'investment', 'ipo'
    ],
    'Salary': [
      'salary', 'sal cr', 'pay credit', 'payroll', 'stipend', 'wages',
      'income', 'remuneration', 'advance salary'
    ],
    'Transfer': [
      'neft', 'rtgs', 'imps', 'upi', 'transfer', 'sent', 'send',
      'wire transfer', 'fund transfer', 'p2p'
    ],
  };
}
