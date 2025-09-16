// Models for football data from the API

class Competition {
  final int id;
  final String name;
  final String code;
  final String type;
  final String emblem;
  final String? plan;
  final Area? area;
  final Season? currentSeason;

  Competition({
    required this.id,
    required this.name,
    required this.code,
    required this.type,
    required this.emblem,
    this.plan,
    this.area,
    this.currentSeason,
  });

  factory Competition.fromJson(Map<String, dynamic> json) {
    return Competition(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      type: json['type'],
      emblem: json['emblem'] ?? '',
      plan: json['plan'],
      area: json['area'] != null ? Area.fromJson(json['area']) : null,
      currentSeason: json['currentSeason'] != null
          ? Season.fromJson(json['currentSeason'])
          : null,
    );
  }
}

class Area {
  final int id;
  final String name;
  final String code;
  final String? flag;

  Area({
    required this.id,
    required this.name,
    required this.code,
    this.flag,
  });

  factory Area.fromJson(Map<String, dynamic> json) {
    return Area(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      flag: json['flag'],
    );
  }
}

class Season {
  final int id;
  final String startDate;
  final String endDate;
  final int? currentMatchday;
  final String winner;

  Season({
    required this.id,
    required this.startDate,
    required this.endDate,
    this.currentMatchday,
    required this.winner,
  });

  factory Season.fromJson(Map<String, dynamic> json) {
    return Season(
      id: json['id'],
      startDate: json['startDate'],
      endDate: json['endDate'],
      currentMatchday: json['currentMatchday'],
      winner: json['winner'] ?? '',
    );
  }
}

class Team {
  final int id;
  final String name;
  final String shortName;
  final String tla;
  final String crest;
  final String address;
  final String website;
  final int founded;
  final String clubColors;
  final String venue;

  Team({
    required this.id,
    required this.name,
    required this.shortName,
    required this.tla,
    required this.crest,
    required this.address,
    required this.website,
    required this.founded,
    required this.clubColors,
    required this.venue,
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'],
      name: json['name'],
      shortName: json['shortName'] ?? '',
      tla: json['tla'] ?? '',
      crest: json['crest'] ?? '',
      address: json['address'] ?? '',
      website: json['website'] ?? '',
      founded: json['founded'] ?? 0,
      clubColors: json['clubColors'] ?? '',
      venue: json['venue'] ?? '',
    );
  }
}

class Match {
  final int id;
  final String utcDate;
  final String status;
  final int matchday;
  final String stage;
  final String group;
  final String lastUpdated;
  final Team homeTeam;
  final Team awayTeam;
  final Score score;

  Match({
    required this.id,
    required this.utcDate,
    required this.status,
    required this.matchday,
    required this.stage,
    required this.group,
    required this.lastUpdated,
    required this.homeTeam,
    required this.awayTeam,
    required this.score,
  });

  factory Match.fromJson(Map<String, dynamic> json) {
    return Match(
      id: json['id'],
      utcDate: json['utcDate'],
      status: json['status'],
      matchday: json['matchday'],
      stage: json['stage'],
      group: json['group'] ?? '',
      lastUpdated: json['lastUpdated'],
      homeTeam: Team.fromJson(json['homeTeam']),
      awayTeam: Team.fromJson(json['awayTeam']),
      score: Score.fromJson(json['score']),
    );
  }
}

class Score {
  final String winner;
  final String duration;
  final ScoreDetail? fullTime;
  final ScoreDetail? halfTime;

  Score({
    required this.winner,
    required this.duration,
    this.fullTime,
    this.halfTime,
  });

  factory Score.fromJson(Map<String, dynamic> json) {
    return Score(
      winner: json['winner'] ?? '',
      duration: json['duration'],
      fullTime: json['fullTime'] != null
          ? ScoreDetail.fromJson(json['fullTime'])
          : null,
      halfTime: json['halfTime'] != null
          ? ScoreDetail.fromJson(json['halfTime'])
          : null,
    );
  }
}

class ScoreDetail {
  final int? home;
  final int? away;

  ScoreDetail({
    this.home,
    this.away,
  });

  factory ScoreDetail.fromJson(Map<String, dynamic> json) {
    return ScoreDetail(
      home: json['home'],
      away: json['away'],
    );
  }
}

// Models for user predictions

class UserPrediction {
  final String id;
  final String userId;
  final int matchId;
  final int homeScore;
  final int awayScore;
  final DateTime createdAt;
  final DateTime updatedAt;
  int? points;

  UserPrediction({
    required this.id,
    required this.userId,
    required this.matchId,
    required this.homeScore,
    required this.awayScore,
    required this.createdAt,
    required this.updatedAt,
    this.points,
  });

  factory UserPrediction.fromJson(Map<String, dynamic> json) {
    return UserPrediction(
      id: json['id'],
      userId: json['userId'],
      matchId: json['matchId'],
      homeScore: json['homeScore'],
      awayScore: json['awayScore'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      points: json['points'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'matchId': matchId,
      'homeScore': homeScore,
      'awayScore': awayScore,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'points': points,
    };
  }
}

// Models for competitions/leagues created by users

class UserCompetition {
  final String id;
  final String name;
  final String description;
  final String creatorId;
  final String inviteCode;
  final DateTime createdAt;
  final List<String> members;
  final List<int> includedCompetitionIds;

  UserCompetition({
    required this.id,
    required this.name,
    required this.description,
    required this.creatorId,
    required this.inviteCode,
    required this.createdAt,
    required this.members,
    required this.includedCompetitionIds,
  });

  factory UserCompetition.fromJson(Map<String, dynamic> json) {
    return UserCompetition(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      creatorId: json['creatorId'],
      inviteCode: json['inviteCode'],
      createdAt: DateTime.parse(json['createdAt']),
      members: List<String>.from(json['members']),
      includedCompetitionIds: List<int>.from(json['includedCompetitionIds']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'creatorId': creatorId,
      'inviteCode': inviteCode,
      'createdAt': createdAt.toIso8601String(),
      'members': members,
      'includedCompetitionIds': includedCompetitionIds,
    };
  }
}

// League standings model
class Player {
  final int id;
  final String name;
  final String firstName;
  final String lastName;
  final String dateOfBirth;
  final String nationality;
  final String position;

  Player({
    required this.id,
    required this.name,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.nationality,
    required this.position,
  });

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      dateOfBirth: json['dateOfBirth'] ?? '',
      nationality: json['nationality'] ?? '',
      position: json['position'] ?? '',
    );
  }
}

class Standing {
  final int position;
  final Team team;
  final int playedGames;
  final String form;
  final int won;
  final int draw;
  final int lost;
  final int points;
  final int goalsFor;
  final int goalsAgainst;
  final int goalDifference;

  Standing({
    required this.position,
    required this.team,
    required this.playedGames,
    required this.form,
    required this.won,
    required this.draw,
    required this.lost,
    required this.points,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.goalDifference,
  });

  factory Standing.fromJson(Map<String, dynamic> json) {
    return Standing(
      position: json['position'],
      team: Team.fromJson(json['team']),
      playedGames: json['playedGames'],
      form: json['form'] ?? '',
      won: json['won'],
      draw: json['draw'],
      lost: json['lost'],
      points: json['points'],
      goalsFor: json['goalsFor'],
      goalsAgainst: json['goalsAgainst'],
      goalDifference: json['goalDifference'],
    );
  }
}

// Top scorer model
class Scorer {
  final Player player;
  final Team team;
  final int goals;
  final int assists;
  final int penalties;

  Scorer({
    required this.player,
    required this.team,
    required this.goals,
    required this.assists,
    required this.penalties,
  });

  factory Scorer.fromJson(Map<String, dynamic> json) {
    return Scorer(
      player: Player.fromJson(json['player']),
      team: Team.fromJson(json['team']),
      goals: json['goals'] ?? 0,
      assists: json['assists'] ?? 0,
      penalties: json['penalties'] ?? 0,
    );
  }
}

// User standings in a competition
class UserStanding {
  final String userId;
  final String userName;
  final int totalPoints;
  final int correctResults;
  final int correctScores;

  UserStanding({
    required this.userId,
    required this.userName,
    required this.totalPoints,
    required this.correctResults,
    required this.correctScores,
  });

  factory UserStanding.fromJson(Map<String, dynamic> json) {
    return UserStanding(
      userId: json['userId'],
      userName: json['userName'],
      totalPoints: json['totalPoints'],
      correctResults: json['correctResults'],
      correctScores: json['correctScores'],
    );
  }
}
