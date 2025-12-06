# syntax=docker/dockerfile:1

# Stage 1: Build the Go HTTP server
FROM golang:1.24-alpine AS go-build

WORKDIR /app

COPY container_src/go.mod ./
RUN go mod download

COPY container_src/*.go ./

RUN CGO_ENABLED=0 GOOS=linux go build -o /server

# Stage 2: Build ParFuse (TypeScript/Node.js FUSE filesystem)
FROM node:20-alpine AS parfuse-build

WORKDIR /parfuse

# Copy ParFuse source
COPY parfuse/package*.json ./
COPY parfuse/tsconfig.json ./
COPY parfuse/src ./src

# Install dependencies and build
RUN npm install && npm run compile

# Stage 3: Runtime image
FROM node:20-alpine

# Install FUSE dependencies
RUN apk add --no-cache ca-certificates fuse fuse-dev bash

# Copy Go server
COPY --from=go-build /server /server

# Copy ParFuse built files
COPY --from=parfuse-build /parfuse/dist /parfuse/dist
COPY --from=parfuse-build /parfuse/node_modules /parfuse/node_modules
COPY --from=parfuse-build /parfuse/package.json /parfuse/package.json

# Copy startup script
COPY container_src/startup.sh /startup.sh
RUN chmod +x /startup.sh

# Create mount directory
RUN mkdir -p /parfuse/mnt

EXPOSE 8080

CMD ["/startup.sh"]
