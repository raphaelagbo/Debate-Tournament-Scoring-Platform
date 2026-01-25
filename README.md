# 🏆 Debate Tournament Scoring Platform

A decentralized smart contract platform for organizing and managing debate tournaments on the Stacks blockchain. This platform enables transparent, immutable scoring and tournament management with automated participant tracking.

## ✨ Features

- 🎪 **Tournament Management**: Create and organize multi-round debate tournaments
- 👥 **Participant Registration**: Secure registration system for debaters
- ⚖️ **Judge Certification**: Certified judge system for scoring debates  
- 🎯 **Debate Scoring**: Transparent scoring mechanism with winner determination
- 📊 **Real-time Rankings**: Live participant rankings and statistics
- 🔒 **Access Control**: Tournament organizer permissions and role management
- 📈 **Tournament Analytics**: Comprehensive tournament statistics and progress tracking

## 🚀 Quick Start

### Prerequisites
- Clarinet installed
- Stacks wallet configured
- Node.js for testing

### Installation

```bash
git clone <repository-url>
cd Debate-Tournament-Scoring-Platform
npm install
```

### Testing
```bash
clarinet check
npm test
```

## 📋 Contract Functions

### Tournament Management

#### `create-tournament`
Create a new debate tournament
```clarity
(create-tournament "Tournament Name" duration-blocks max-participants total-rounds min-score max-score)
```

#### `end-tournament` 
End an active tournament (organizer only)
```clarity
(end-tournament tournament-id)
```

#### `advance-tournament-round`
Progress tournament to next round (organizer only)  
```clarity
(advance-tournament-round tournament-id)
```

### Participant Functions

#### `register-participant`
Register as tournament participant
```clarity
(register-participant tournament-id "Your Name" "Your School")
```

#### `remove-participant`
Remove participant from tournament (organizer only)
```clarity
(remove-participant tournament-id participant-principal)
```

### Judge Operations

#### `add-judge`
Add certified judge to tournament (organizer only)
```clarity
(add-judge tournament-id judge-principal "Judge Name")
```

### Debate Management

#### `create-debate`
Schedule new debate between participants (organizer only)
```clarity
(create-debate tournament-id round participant-a participant-b judge "Debate Topic")
```

#### `score-debate`
Score completed debate (judge only)
```clarity
(score-debate debate-id score-a score-b)
```

### Query Functions

#### `get-tournament`
Retrieve tournament information
```clarity
(get-tournament tournament-id)
```

#### `get-participant`
Get participant details and stats
```clarity
(get-participant tournament-id participant-principal)
```

#### `get-participant-ranking`
Get participant ranking with win rate
```clarity
(get-participant-ranking tournament-id participant-principal)
```

#### `get-debate`
Retrieve debate information
```clarity
(get-debate debate-id)
```

#### `get-tournament-stats`
Get comprehensive tournament statistics
```clarity
(get-tournament-stats tournament-id)
```

## 🏗️ Data Structure

### Tournament
- Name, organizer, duration
- Participant limits and round structure  
- Current status and progress
- Configurable scoring parameters

### Participants
- Name, school affiliation
- Total score and win/loss record
- Active status tracking

### Debates  
- Tournament and round association
- Participant matchups and assigned judge
- Individual scores and winner determination
- Debate topic and completion status

### Judges
- Certification status
- Debate judging history
- Tournament-specific assignments

## 🔧 Configuration

Tournament settings include:
- **Scoring Range**: Minimum and maximum scores per debate
- **Duration**: Tournament length in blocks  
- **Capacity**: Maximum participant limits
- **Rounds**: Total tournament rounds

## 🎪 Tournament Workflow

1. **Setup**: Organizer creates tournament with parameters
2. **Registration**: Participants register with name/school
3. **Judge Assignment**: Organizer adds certified judges  
4. **Debate Scheduling**: Organizer creates debate matchups
5. **Scoring**: Judges score completed debates
6. **Progress**: Tournament advances through rounds
7. **Completion**: Final rankings and tournament end

## 🛡️ Security Features

- **Role-based Access**: Tournament organizers, judges, and participants
- **Input Validation**: Score ranges and tournament state checks
- **Immutable Records**: All scores and results permanently recorded
- **Anti-tampering**: Debate scoring locked after completion

## 📊 Analytics

Track comprehensive tournament metrics:
- Participant performance and rankings
- Judge activity and debate counts  
- Tournament progress and remaining time
- Win rates and scoring averages

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)  
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🎯 Roadmap

- [ ] Multi-tournament support
- [ ] Advanced scoring algorithms  
- [ ] Tournament brackets visualization
- [ ] Real-time debate streaming integration
- [ ] Mobile app interface
- [ ] NFT tournament certificates
