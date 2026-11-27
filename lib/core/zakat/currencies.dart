class Currency {
  const Currency(this.code, this.en, this.ar);
  final String code;
  final String en;
  final String ar;
}

const List<Currency> currencies = [
  Currency('USD', 'US Dollar', 'دولار أمريكي'),
  Currency('SAR', 'Saudi Riyal', 'ريال سعودي'),
  Currency('AED', 'UAE Dirham', 'درهم إماراتي'),
  Currency('EGP', 'Egyptian Pound', 'جنيه مصري'),
  Currency('KWD', 'Kuwaiti Dinar', 'دينار كويتي'),
  Currency('QAR', 'Qatari Riyal', 'ريال قطري'),
  Currency('BHD', 'Bahraini Dinar', 'دينار بحريني'),
  Currency('OMR', 'Omani Rial', 'ريال عماني'),
  Currency('JOD', 'Jordanian Dinar', 'دينار أردني'),
  Currency('MAD', 'Moroccan Dirham', 'درهم مغربي'),
  Currency('DZD', 'Algerian Dinar', 'دينار جزائري'),
  Currency('TND', 'Tunisian Dinar', 'دينار تونسي'),
  Currency('IQD', 'Iraqi Dinar', 'دينار عراقي'),
  Currency('LBP', 'Lebanese Pound', 'ليرة لبنانية'),
  Currency('TRY', 'Turkish Lira', 'ليرة تركية'),
  Currency('GBP', 'British Pound', 'جنيه إسترليني'),
  Currency('EUR', 'Euro', 'يورو'),
  Currency('CAD', 'Canadian Dollar', 'دولار كندي'),
  Currency('AUD', 'Australian Dollar', 'دولار أسترالي'),
  Currency('PKR', 'Pakistani Rupee', 'روبية باكستانية'),
  Currency('INR', 'Indian Rupee', 'روبية هندية'),
  Currency('BDT', 'Bangladeshi Taka', 'تاكا بنغلاديشية'),
  Currency('MYR', 'Malaysian Ringgit', 'رينغيت ماليزي'),
  Currency('IDR', 'Indonesian Rupiah', 'روبية إندونيسية'),
];
