class Team {
  final String id;
  String name;
  final String group;
  final String flag;

  Team({required this.id, required this.name, required this.group, this.flag = ''});

  Team copyWith({String? name}) {
    return Team(id: id, name: name ?? this.name, group: group, flag: flag);
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'group': group, 'flag': flag};

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        id: json['id'] as String,
        name: json['name'] as String,
        group: json['group'] as String,
        flag: json['flag'] as String? ?? '',
      );
}
