class K {
  static const baseUrl = 'https://kycs.redditmaster.me';
  static const startPath = '/api/v1/start';
  static const resultPath = '/api/v1/result';
  static const startHtmlUrl = 'https://kycs.redditmaster.me/start/';

  static const startTimeoutSeconds = 15;

  static const defaultDoc1Name = 'Passport';
  static const defaultDoc2Name = 'ID card';
  static const defaultLivenessColors = <String>[
    '#FF523E', '#31E03B', '#3C4BFF',
    '#FF5DFF', '#FFF43B', '#00EEDD',
  ];

  static const portraitMsg = 'Please capture the portrait page of your document';
  static const frontMsg = 'Please capture the front side of your document';
  static const backMsg = 'Please capture the back side of your document';

  static const headPrompts = <String>[
    'Turn your head left',
    'Turn your head right',
    'Turn your head up',
    'Turn your head down',
    'Please move your head to complete the circle',
  ];

  static const uploadKeys = <String>[
    'front', 'back', 'docvid', 'selfvid',
    'c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7',
  ];
}
