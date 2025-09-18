# Agrofly - Agro-Drone Flight Logs 🚁🌾

A comprehensive smart contract system for verified agricultural drone flight missions, specializing in pesticide application and survey operations.

## Overview

Agrofly is a blockchain-based flight logging system designed for agricultural drone operations. It provides transparent, immutable records of drone missions including pesticide applications, crop surveys, and field monitoring activities.

## Features

### 🎯 Mission Management
- Create and track pesticide application missions
- Log agricultural survey flights
- Record mission parameters and outcomes
- Verify mission completion with on-chain proof

### 📊 Flight Data Logging
- Comprehensive flight path recording
- Weather condition tracking
- Operational parameter validation
- Real-time status updates

### ✅ Verification System
- Mission authenticity verification
- Operator certification tracking
- Equipment validation logs
- Compliance reporting

## Smart Contracts

### Flight Logger Contract
The core contract handles:
- Mission registration and tracking
- Flight data storage and retrieval
- Operator management
- Mission verification and completion

### Mission Verifier Contract
Specialized contract for:
- Mission authenticity verification
- Compliance checking
- Audit trail management
- Reporting and analytics

## Usage

1. **Register Operator**: Drone operators register with certification details
2. **Create Mission**: Define mission parameters (area, type, chemicals, etc.)
3. **Log Flight**: Record real-time flight data and operations
4. **Verify Completion**: Submit proof of mission completion
5. **Audit**: Review mission logs and compliance reports

## Technology Stack

- **Blockchain**: Stacks (STX)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Mission Types

- **Pesticide Application**: Chemical spray operations with precise coverage tracking
- **Crop Survey**: Aerial monitoring and assessment flights  
- **Field Mapping**: Boundary and topographical surveying
- **Health Monitoring**: Plant health and stress detection missions

## Compliance & Safety

Agrofly ensures adherence to agricultural aviation regulations:
- Chemical usage logging
- Flight path restrictions
- Weather condition validation
- Operator certification requirements
- Environmental impact tracking

## Installation & Setup

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project
cd agrofly

# Install dependencies  
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

## Contributing

1. Fork the repository
2. Create feature branch
3. Implement changes with tests
4. Submit pull request

## License

This project is licensed under the MIT License.

---

*Revolutionizing agricultural drone operations with blockchain transparency and verification.*
