# VarianceOracle

A decentralized oracle system for calculating and storing Bitcoin volatility indices using historical price data on the Stacks blockchain. VarianceOracle provides variance and volatility metrics for DeFi applications requiring reliable Bitcoin price volatility measurements.

## Overview

VarianceOracle is a Clarity smart contract that enables authorized operators to submit Bitcoin price data and automatically calculates statistical volatility measures. The system maintains historical price records and computes variance and volatility metrics using standard statistical methods, making this data available to other smart contracts and applications.

## Features

- **Decentralized Price Data Storage**: Store up to 100 Bitcoin price data points with timestamp-indexed retrieval
- **Volatility Calculation**: Automatic calculation of variance and standard deviation (volatility) from historical price data
- **Historical Tracking**: Maintains historical volatility records indexed by block height
- **Operator Management**: Flexible authorization system for trusted data providers
- **Batch Price Submission**: Submit up to 20 price data points in a single transaction
- **Oracle Toggle**: Owner can enable/disable the oracle for maintenance or emergency situations
- **Read-Only Access**: Comprehensive query functions for retrieving oracle data and status
- **Timestamp Registry**: Prevents duplicate submissions at the same timestamp
- **Statistical Validation**: Requires minimum of 10 data points for reliable volatility calculations

## Technical Specifications

### Smart Contract Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Constants

- **Minimum Data Points**: 10 (required for variance calculation)
- **Maximum Data Points**: 100 (per calculation)
- **Maximum Batch Size**: 20 price submissions per transaction
- **Price Format**: Satoshis with 8 decimal precision

### Data Structures

**Data Variables**:
- `oracle-enabled`: Boolean flag for oracle operational status
- `data-point-count`: Total number of price points stored
- `latest-volatility`: Most recent volatility calculation (standard deviation)
- `latest-variance`: Most recent variance calculation
- `last-update-block`: Block height of last price data submission

**Data Maps**:
- `authorized-operators`: Tracks authorized principals who can submit data
- `price-data`: Maps timestamps to BTC prices (in satoshis)
- `historical-volatility`: Maps block heights to historical variance values
- `timestamp-registry`: Tracks recorded timestamps to prevent duplicates

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation restricted to contract owner |
| u101 | `err-not-authorized` | Caller is not an authorized operator |
| u102 | `err-invalid-price` | Price value must be greater than zero |
| u103 | `err-insufficient-data` | Not enough data points for calculation |
| u104 | `err-timestamp-exists` | Timestamp already recorded |
| u105 | `err-invalid-window` | Data window exceeds maximum size |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/VarianceOracle.git
cd VarianceOracle
```

2. Install Clarinet (if not already installed):
```bash
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.8.0/clarinet-linux-x64.tar.gz | tar xz
```

3. Check the project structure:
```bash
cd VarianceOracle_contract
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Authorizing Operators

Only the contract owner can add or remove authorized operators:

```clarity
;; Add a new operator
(contract-call? .VarianceOracle add-operator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Remove an operator
(contract-call? .VarianceOracle remove-operator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Submitting Price Data

Authorized operators can submit Bitcoin price data:

```clarity
;; Submit a single price point
;; timestamp: Unix timestamp
;; price: BTC price in satoshis (8 decimal places)
(contract-call? .VarianceOracle submit-price u1234567890 u4500000000000)

;; Batch submission (up to 20 data points)
(contract-call? .VarianceOracle submit-prices-batch
  (list
    {timestamp: u1234567890, price: u4500000000000}
    {timestamp: u1234567891, price: u4505000000000}
    {timestamp: u1234567892, price: u4510000000000}
  )
)
```

### Calculating Volatility

After sufficient price data is collected (minimum 10 points):

```clarity
;; Calculate variance and volatility from a list of timestamps
(contract-call? .VarianceOracle calculate-variance
  (list u1234567890 u1234567891 u1234567892 u1234567893 u1234567894
        u1234567895 u1234567896 u1234567897 u1234567898 u1234567899)
)
```

### Querying Data

Read-only functions to retrieve oracle data:

```clarity
;; Get latest volatility metrics
(contract-call? .VarianceOracle get-latest-volatility)
;; Returns: {volatility: uint, variance: uint, last-update: uint}

;; Get price at specific timestamp
(contract-call? .VarianceOracle get-price u1234567890)

;; Get historical volatility at block height
(contract-call? .VarianceOracle get-historical-volatility u50000)

;; Check oracle status
(contract-call? .VarianceOracle get-oracle-status)
;; Returns: {enabled: bool, data-points: uint, latest-volatility: uint,
;;          latest-variance: uint, last-update: uint}

;; Check if address is authorized operator
(contract-call? .VarianceOracle is-authorized 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total data point count
(contract-call? .VarianceOracle get-data-point-count)

;; Check if timestamp exists
(contract-call? .VarianceOracle has-timestamp u1234567890)
```

### Managing Oracle State

Contract owner operations:

```clarity
;; Toggle oracle on/off
(contract-call? .VarianceOracle toggle-oracle)

;; Check if oracle is enabled
(contract-call? .VarianceOracle is-oracle-enabled)

;; Get contract owner
(contract-call? .VarianceOracle get-owner)
```

## Contract Functions Documentation

### Public Functions

#### Authorization Management

**add-operator**
- **Parameters**: `operator: principal`
- **Returns**: `(response bool uint)`
- **Access**: Owner only
- **Description**: Adds a new authorized operator who can submit price data

**remove-operator**
- **Parameters**: `operator: principal`
- **Returns**: `(response bool uint)`
- **Access**: Owner only
- **Description**: Removes an authorized operator's permissions

**toggle-oracle**
- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Access**: Owner only
- **Description**: Toggles the oracle between enabled and disabled states

#### Data Submission

**submit-price**
- **Parameters**: `timestamp: uint`, `price: uint`
- **Returns**: `(response bool uint)`
- **Access**: Authorized operators only
- **Description**: Submits a single BTC price data point with timestamp
- **Validations**: Oracle must be enabled, price > 0, timestamp must be unique

**submit-prices-batch**
- **Parameters**: `data: (list 20 {timestamp: uint, price: uint})`
- **Returns**: `(response bool uint)`
- **Access**: Authorized operators only
- **Description**: Submits up to 20 price data points in a single transaction

#### Volatility Calculation

**calculate-variance**
- **Parameters**: `timestamps: (list 100 uint)`
- **Returns**: `(response uint uint)`
- **Access**: Public
- **Description**: Calculates variance and volatility from specified timestamps
- **Requirements**: Minimum 10 timestamps, maximum 100 timestamps
- **Algorithm**: Standard variance formula: Var = Sum((Xi - Mean)^2) / N
- **Side Effects**: Updates `latest-variance`, `latest-volatility`, and stores in `historical-volatility`

### Read-Only Functions

**is-authorized**
- **Parameters**: `operator: principal`
- **Returns**: `bool`
- **Description**: Checks if a principal is an authorized operator

**get-price**
- **Parameters**: `timestamp: uint`
- **Returns**: `(optional uint)`
- **Description**: Retrieves price data at a specific timestamp

**get-latest-volatility**
- **Parameters**: None
- **Returns**: `(response {volatility: uint, variance: uint, last-update: uint} uint)`
- **Description**: Returns the most recent volatility calculation results

**get-historical-volatility**
- **Parameters**: `block-height-param: uint`
- **Returns**: `(optional uint)`
- **Description**: Retrieves historical variance value at a specific block height

**get-data-point-count**
- **Parameters**: None
- **Returns**: `(response uint uint)`
- **Description**: Returns total number of price data points stored

**is-oracle-enabled**
- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Description**: Checks if the oracle is currently enabled

**get-owner**
- **Parameters**: None
- **Returns**: `(response principal uint)`
- **Description**: Returns the contract owner's principal

**has-timestamp**
- **Parameters**: `timestamp: uint`
- **Returns**: `(response bool uint)`
- **Description**: Checks if a timestamp has been recorded

**get-oracle-status**
- **Parameters**: None
- **Returns**: `(response {enabled: bool, data-points: uint, latest-volatility: uint, latest-variance: uint, last-update: uint} uint)`
- **Description**: Returns comprehensive oracle status information

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .VarianceOracle get-oracle-status)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet deployments show --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production values

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on the Stacks Explorer:
```
https://explorer.stacks.co/txid/<transaction-id>
```

### Post-Deployment Steps

1. **Authorize Operators**: Add trusted principals as authorized operators
2. **Test Data Submission**: Submit test price data to verify functionality
3. **Monitor Oracle**: Set up monitoring for the `last-update-block` variable
4. **Configure Access**: Document the contract address for integration partners

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract owner (deployer) can add/remove operators and toggle the oracle
- **Operator Privileges**: Only authorized operators can submit price data
- **Public Calculations**: Anyone can trigger variance calculations to ensure transparency

### Data Integrity

- **Timestamp Protection**: Duplicate timestamps are rejected to prevent data manipulation
- **Price Validation**: All prices must be greater than zero
- **Oracle Toggle**: Owner can disable the oracle in case of security concerns
- **Immutable Data**: Once submitted, price data cannot be modified or deleted

### Best Practices

1. **Operator Selection**: Only authorize trusted entities with reliable price data sources
2. **Regular Updates**: Maintain consistent price data submissions to ensure accuracy
3. **Monitoring**: Implement off-chain monitoring for unusual volatility spikes
4. **Data Source Diversity**: Use multiple operators to reduce single-point-of-failure risks
5. **Timestamp Validation**: Ensure timestamps are reasonable and sequential
6. **Testing**: Thoroughly test all functions on testnet before mainnet deployment

### Known Limitations

- **Fixed Precision**: Price data uses satoshi precision (8 decimals)
- **Storage Constraints**: No automatic data pruning; old data remains indefinitely
- **Calculation Limits**: Maximum 100 data points per variance calculation
- **Square Root Approximation**: Uses Newton's method for volatility calculation (5 iterations)
- **No Price Feeds**: Does not include built-in external price feed integration

### Audit Recommendations

Before production use, consider:
- Independent security audit of the variance calculation logic
- Stress testing with large datasets (approaching 100 data points)
- Verification of square root approximation accuracy for expected price ranges
- Testing edge cases (extreme volatility, minimal price movements)
- Review of operator authorization procedures

## Integration Guide

### For DeFi Applications

Applications can integrate VarianceOracle by:

1. **Read Latest Volatility**:
```clarity
(unwrap! (contract-call? .VarianceOracle get-latest-volatility) default-value)
```

2. **Check Data Freshness**:
```clarity
(let ((status (unwrap! (contract-call? .VarianceOracle get-oracle-status) default)))
  (get last-update status))
```

3. **Use in Risk Calculations**:
```clarity
(define-private (calculate-risk-adjusted-value (amount uint))
  (let ((volatility-data (unwrap! (contract-call? .VarianceOracle get-latest-volatility)
                                  (err u500))))
    ;; Apply volatility-based adjustments
    (/ (* amount u10000) (+ u10000 (get volatility volatility-data)))
  )
)
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem. Special thanks to the Stacks community for developing robust tooling and documentation.
