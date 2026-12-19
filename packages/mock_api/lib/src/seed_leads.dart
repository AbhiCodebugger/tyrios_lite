List<Map<String, dynamic>> seedLeads(DateTime now) {
  const leads = [
    'Ananya Hegde',
    'Rohan Shetty',
    'Kavya Gowda',
    'Manjunath Rao',
    'Divya Nayak',
    'Suresh Kulkarni',
    'Pooja Bhat',
    'Vikram Patil',
    'Meghana Reddy',
    'Arjun Kamath',
    'Latha Murthy',
    'Naveen Kumar',
    'Shruthi Prabhu',
    'Girish Acharya',
    'Rekha Naik',
    'Prashanth Joshi',
    'Sneha Iyer',
    'Harish Gowda',
    'Deepa Shenoy',
    'Mahesh Desai',
    'Nandini Rao',
    'Kiran Hegde',
    'Swathi Menon',
    'Raghavendra Bhat',
    'Anitha Shetty',
    'Sandeep Pai',
    'Chaitra Kulal',
    'Bharath Reddy',
    'Usha Kamath',
    'Tejas Patil',
  ];
  const companies = [
    'Sri Lakshmi Stores, Mysuru',
    'Kamath Electronics, Mangaluru',
    'Namma Mart, Bengaluru',
    'Hubli Hardware Hub, Hubballi',
    'Coastal Traders, Udupi',
    'Malnad Provisions, Shivamogga',
    'Belagavi Retail Co, Belagavi',
    'Kaveri Agencies, Mandya',
    'Tumakuru Tyres, Tumakuru',
    'Davanagere Distributors, Davanagere',
  ];
  const statuses = ['new', 'contacted', 'qualified', 'won', 'lost'];
  return List.generate(leads.length, (i) {
    return <String, dynamic>{
      'id': '00000000-0000-4000-8000-${(i + 1).toString().padLeft(12, '0')}',
      'name': leads[i],
      'company': companies[i % companies.length],
      'phone': '9845${100000 + i * 7919}',
      'status': statuses[i % statuses.length],
      'assignedTo': i.isEven ? 'rep1@tyrios.test' : 'rep2@tyrios.test',
      'version': 1,
      'updatedAt': now
          .subtract(Duration(hours: i * 3))
          .toUtc()
          .toIso8601String(),
    };
  });
}
