# Dockerfile for Clyde testing environment
# Provides isolated environment that doesn't interfere with host data

FROM golang:1.24.5-alpine AS builder

# Install git for go modules that might need it
RUN apk add --no-cache git

# Set working directory
WORKDIR /app

# Copy go mod files first for better caching
COPY go.mod go.sum ./

# Download dependencies
RUN go mod download

# Copy source code
COPY . .

# Build the binary
RUN go build -o clyde .

# Runtime stage
FROM alpine:latest

# Install bash for test scripts
RUN apk add --no-cache bash

# Create non-root user for testing
RUN adduser -D -s /bin/bash testuser

# Set up isolated home directory
WORKDIR /home/testuser/clyde

# Copy binary and test scripts
COPY --from=builder /app/clyde ./
COPY --from=builder /app/test.sh ./
COPY --from=builder /app/quick-test.sh ./

# Make scripts executable
RUN chmod +x test.sh quick-test.sh clyde

# Change ownership to test user
RUN chown -R testuser:testuser /home/testuser

# Switch to test user
USER testuser

# Set HOME environment variable for proper ~/.clyde/ path resolution
ENV HOME=/home/testuser

# Default command runs quick test
CMD ["./quick-test.sh"]
