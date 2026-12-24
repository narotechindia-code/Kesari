class UserProfile {
  final String name;
  final String username;
  final String age;
  final String state;
  final String country;
  final String nickname;
  final String occupation;
  final String moreAboutMe;

  UserProfile({
    this.name = '',
    this.username = '',
    this.age = '',
    this.state = 'Maharashtra',
    this.country = 'India',
    this.nickname = '',
    this.occupation = '',
    this.moreAboutMe = '',
  });

  UserProfile copyWith({
    String? name,
    String? username,
    String? age,
    String? state,
    String? country,
    String? nickname,
    String? occupation,
    String? moreAboutMe,
  }) {
    return UserProfile(
      name: name ?? this.name,
      username: username ?? this.username,
      age: age ?? this.age,
      state: state ?? this.state,
      country: country ?? this.country,
      nickname: nickname ?? this.nickname,
      occupation: occupation ?? this.occupation,
      moreAboutMe: moreAboutMe ?? this.moreAboutMe,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'username': username,
        'age': age,
        'state': state,
        'country': country,
        'nickname': nickname,
        'occupation': occupation,
        'moreAboutMe': moreAboutMe,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] ?? '',
        username: json['username'] ?? '',
        age: json['age'] ?? '',
        state: json['state'] ?? 'Maharashtra',
        country: json['country'] ?? 'India',
        nickname: json['nickname'] ?? '',
        occupation: json['occupation'] ?? '',
        moreAboutMe: json['moreAboutMe'] ?? '',
      );
}
