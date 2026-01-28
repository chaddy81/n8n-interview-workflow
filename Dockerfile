# n8n (Alpine) with Claude Code installed from npm
FROM n8nio/n8n:latest

USER root

# Install Node, npm, and bash (optional)
RUN apk add --no-cache bash npm

# Install Claude Code globally
RUN npm install -g @anthropic-ai/claude-code

# Verify install
RUN claude --version || true

USER node
