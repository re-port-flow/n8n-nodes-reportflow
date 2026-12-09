# PRJ-3-2351 / PRJ-3-2745 / PRJ-3-3286: n8n本体とAlpine 3.22を維持し、同じ24系の修正済みNodeだけを取得する。
# node-patch は上流で 3.23 が廃止されたため、3.22 に最も近い alpine3.24 を使う（2026-12-09 公開、amd64/arm64 とも NODE_VERSION=24.24.0）。
FROM node:24.24.0-alpine3.24@sha256:0a86784c21bbebb1d901d01fcfb06659da580c0d7e81a712d93e4fa2fb3a89f0 AS node-patch

# n8n 本体も digest で固定する（タグの差し替え・共有 dind のキャッシュ汚染で、レビューしていないイメージが使われないように。PRJ-3-3286）
FROM n8nio/n8n:1.123.47@sha256:b4f2caf56d0ed73b007b4d569c6753f6c7eab80ec287ecdd0defcbfb648b7744

USER root

# /usr/local/bin/nodeはn8nの既存Node実体へのリンク。COPYで実体を置換し旧バイナリを残さない。
COPY --from=node-patch /usr/local/bin/node /usr/local/bin/node
ENV NODE_VERSION=24.24.0
RUN node -e "if (process.version !== 'v24.24.0') process.exit(1)"

RUN mkdir -p /opt/custom-nodes/n8n-nodes-reportflow/node_modules

COPY --chown=node:node dist/ /opt/custom-nodes/n8n-nodes-reportflow/dist/
COPY --chown=node:node package.json /opt/custom-nodes/n8n-nodes-reportflow/

# n8n-workflow を n8n 内部 node_modules からシンボリックリンク
# cp -rP でエントリポイントスクリプトが EFS へコピーする際にリンクを保持する
RUN ln -sf /usr/local/lib/node_modules/n8n/node_modules/n8n-workflow \
      /opt/custom-nodes/n8n-nodes-reportflow/node_modules/n8n-workflow && \
    chown -R node:node /opt/custom-nodes

COPY --chmod=755 docker-entrypoint-custom.sh /usr/local/bin/docker-entrypoint-custom.sh

USER node

ENTRYPOINT ["tini", "--", "/usr/local/bin/docker-entrypoint-custom.sh"]
