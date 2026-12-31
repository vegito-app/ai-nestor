# Changelog

All notable changes to this project will be documented in this file. See [standard-version](https://github.com/conventional-changelog/standard-version) for commit guidelines.

### [0.0.11](https://github.com/vegito-app/ai-nestor/compare/v0.0.10...v0.0.11) (2026-12-31)


### Features

* **nestor-github:** isolate issuers and scope the pilot Git helper ([7f7bbde](https://github.com/vegito-app/ai-nestor/commit/7f7bbde8c3ff0e6ed9e3ba4d3277d60fa42a7391))

### [0.0.10](https://github.com/vegito-app/ai-nestor/compare/v0.0.9...v0.0.10) (2026-12-31)


### Features

* **devcontainer:** add initialization script and configure GPU mode ([e657da4](https://github.com/vegito-app/ai-nestor/commit/e657da44d1132aa5338ff55b13e6c5184c8a1f05))
* **docker-compose:** update environment variables and fix paths in SSH bridge configuration ([90b8f20](https://github.com/vegito-app/ai-nestor/commit/90b8f20ed04ea6f9218befddc7516ac9f3ce797c))
* **docker-compose:** update environment variables and fix paths in SSH bridge configuration ([2b27f85](https://github.com/vegito-app/ai-nestor/commit/2b27f8510aed633c67480694e77e29ee38d93d0b))
* **docker:** add GitHub CLI installation to Dockerfile ([b94482f](https://github.com/vegito-app/ai-nestor/commit/b94482fbd0f6630c9646d8fbbaa470bdba2f4a36))
* **github:** issue scoped installation tokens and add Git and gh helpers ([18c75db](https://github.com/vegito-app/ai-nestor/commit/18c75db4f3e3e153a9fc2a65ef2e33a8260c5838))
* **nestor:** isolate the SSH bridge and add opt-in desktop builds ([27e1f37](https://github.com/vegito-app/ai-nestor/commit/27e1f37fb61948e6fa53780b9d15b71081f85546))
* **nestor:** preserve desktop profiles, provision cached apps and expose optional KVM ([9169267](https://github.com/vegito-app/ai-nestor/commit/9169267ae6ba8c3cd7dddd57d183fd18bd58d9c9))
* **nestor:** preserve desktop profiles, provision cached apps and expose optional KVM ([1253e3c](https://github.com/vegito-app/ai-nestor/commit/1253e3c53067ac36c7554782eed580f4013b9100))
* **nestor:** start T3 Desktop with Xpra and support optional CLI mode ([3f5f0dc](https://github.com/vegito-app/ai-nestor/commit/3f5f0dc6b3946ffd081a23202ac9c08044b9dfdc))
* opt-in bootstrap of bundled Hermes Webapp basic authentication ([e63a404](https://github.com/vegito-app/ai-nestor/commit/e63a4044bef4a4995a446628827ea5c7e7ed9b4a))
* **ssh-bridge:** add SSH bridge port to docker-compose and update script permissions ([a45395c](https://github.com/vegito-app/ai-nestor/commit/a45395c4a6231dafa78766f8b1361bcd164a16d5))
* **ssh-bridge:** update SSH bridge image to use new registry path ([6a7ba32](https://github.com/vegito-app/ai-nestor/commit/6a7ba32523cb7d0abc41df4bcebb6e6640d4d9ae))


### Bug Fixes

* **ci:** queue main releases to prevent overlapping builds ([ff2935c](https://github.com/vegito-app/ai-nestor/commit/ff2935c92a73bae5de2b3cab1e5c5804f67746a5))
* **devcontainer:** add host-only CDI initialization script ([2823101](https://github.com/vegito-app/ai-nestor/commit/282310184b07b110d75bd917b035245b20f9b2e6))
* **devcontainer:** handle containerized remote CLI without host CDI provisioning ([e4099ea](https://github.com/vegito-app/ai-nestor/commit/e4099ea3a1687d915e97011920f5d68cf78526be))
* preserve running Nestor on CDI failure and avoid printing Compose secrets ([befa31d](https://github.com/vegito-app/ai-nestor/commit/befa31da8ac3ed683a9929ce24061c85d4bd2e6f))
* **ssh-bridge:** correct keys directory path in SSH bridge script ([ee7009a](https://github.com/vegito-app/ai-nestor/commit/ee7009a90a0ad1f6e34baed7994c1a6c232946de))
* **ssh-bridge:** corriger le chemin du fichier authorized_keys dans la configuration SSH ([667f476](https://github.com/vegito-app/ai-nestor/commit/667f476aaea202fcc996835672ecef7f3de9f897))
* **ssh-bridge:** corriger le chemin du fichier authorized_keys et supprimer le port SSH inutilisé ([689c3e9](https://github.com/vegito-app/ai-nestor/commit/689c3e95844d5b79e9f811c5adf779bf497784b0))
* **ssh-bridge:** rename cache variable for SSH bridge to improve clarity ([df6c32b](https://github.com/vegito-app/ai-nestor/commit/df6c32bf14025908230d7f819901df42fec8d42e))

### [0.0.9](https://github.com/vegito-app/ai-nestor/compare/v0.0.8...v0.0.9) (2026-12-23)


### Bug Fixes

* **compose:** resolve the external Nestor network consistently per stack ([4d7d18f](https://github.com/vegito-app/ai-nestor/commit/4d7d18f8fc885433d59d249f3471e41e7f751563))

### [0.0.8](https://github.com/vegito-app/ai-nestor/compare/v0.0.7...v0.0.8) (2026-12-23)


### Features

* integrate optional SSH bridge into Nestor rootless runtime ([17bb900](https://github.com/vegito-app/ai-nestor/commit/17bb900570e9aa4da65d1d5fd8d739035ecc3544))
* isolate NVIDIA GPU configuration and provision opt-in DinD CDI on host ([7f290fe](https://github.com/vegito-app/ai-nestor/commit/7f290fefae627eecfb687efb60aa8d4c8259e737))


### Bug Fixes

* **ssh-bridge:** include host override in actual launcher ([7103184](https://github.com/vegito-app/ai-nestor/commit/710318416034f149bfbd41c304b8e4731ecb8e12))
* **ssh-bridge:** isolate agent authorization in Nestor instance data ([8612bfb](https://github.com/vegito-app/ai-nestor/commit/8612bfb07dd14ad540b762f95666a1dcfaa5fccd))
* **ssh-bridge:** reuse existing workspace and native authorized_keys ([91ff515](https://github.com/vegito-app/ai-nestor/commit/91ff515444be7b026542793db5cfef774bcf3b11))
* **startup:** fail fast on Compose errors and require live Hermes Webapp ([58f30b5](https://github.com/vegito-app/ai-nestor/commit/58f30b5d6da2ea19f0d1e949a74ab2de504404ea))
* update Docker image version and improve command execution in Compose files ([72fd5b6](https://github.com/vegito-app/ai-nestor/commit/72fd5b646fa2fac6fe450a5d6464f45a79804c2f))

### [0.0.7](https://github.com/vegito-app/ai-nestor/compare/v0.0.6...v0.0.7) (2026-12-21)


### Features

* **container-agent:** ajouter la configuration du webapp et mettre à jour le proxy ([50963db](https://github.com/vegito-app/ai-nestor/commit/50963db0b9df729e3794b7224e44a6b550b940a6))


### Bug Fixes

* **docker-compose:** supprimer l'image obsolète du service nestor ([7a4bc0c](https://github.com/vegito-app/ai-nestor/commit/7a4bc0ce1807d6c9e596dd01ff9991182ccfdb1b))

### [0.0.6](https://github.com/vegito-app/ai-nestor/compare/v0.0.5...v0.0.6) (2026-12-20)


### Features

* **mcp:** serve local workstation tools over stdio with explicit checkout aliases ([252c81a](https://github.com/vegito-app/ai-nestor/commit/252c81a862dfd9e46648e933d21c3af92277b8e0))
* **ollama:** ajouter le modèle 35b-a3b et mettre à jour les tailles de modèle ([3a9b460](https://github.com/vegito-app/ai-nestor/commit/3a9b4600526facb1ba3867f683474a4fa050130b))


### Bug Fixes

* **container-agent:** supprimer les appels à hermes gateway et check_children dans le mode full ([f050346](https://github.com/vegito-app/ai-nestor/commit/f0503460724824338f7d9fe4c0ed31c899ed5c34))
* **docker.mk:** simplifier la génération de tags en supprimant le script jq obsolète ([f0da35e](https://github.com/vegito-app/ai-nestor/commit/f0da35e97e91d70225fa78093dba2e015587ca5e))
* **docker:** mettre à jour la version de l'image Docker à v0.0.60 ([1f744bb](https://github.com/vegito-app/ai-nestor/commit/1f744bbb0b5212c98083ae974e8f6d517b4a4000))

### [0.0.5](https://github.com/vegito-app/ai-nestor/compare/v0.0.4...v0.0.5) (2026-12-16)


### Bug Fixes

* **container-entrypoint:** rétablir le lancement de nestor compose dans le script d'entrée ([60dfc91](https://github.com/vegito-app/ai-nestor/commit/60dfc9167a12f30f587993bb510fe7fb8a383d00))
* **container-install:** améliorer la gestion de la persistance du cache pip ([d92451a](https://github.com/vegito-app/ai-nestor/commit/d92451a11cc9d2dd0e29124c75c22ef7676e094c))
* **docker-bake:** mettre à jour le nom de l'image publique Nestor ([c0d2063](https://github.com/vegito-app/ai-nestor/commit/c0d20639aafefad4ba1d31369793b3abb30c5273))

### [0.0.4](https://github.com/vegito-app/ai-nestor/compare/v0.0.3...v0.0.4) (2026-12-16)


### Features

* **docs:** représenter les images externes des contextes Bake ([faa7f40](https://github.com/vegito-app/ai-nestor/commit/faa7f403032c446307471f419e44ed8f3bceb6de))
* **make:** documenter les images Nestor et Lite par groupe Bake ([73942eb](https://github.com/vegito-app/ai-nestor/commit/73942ebd642f9e1af71e195ecf35722567beeaed))

### [0.0.3](https://github.com/vegito-app/ai-nestor/compare/v0.0.2...v0.0.3) (2026-12-16)


### Features

* **docker:** ajouter des cibles de construction et de gestion des images Docker pour Nestor ([0c4db59](https://github.com/vegito-app/ai-nestor/commit/0c4db59d5f9512f791021beae9d81782df04b8c9))
* **docker:** ajouter un fichier docker-helper.mk pour la gestion des helpers Docker ([a736e79](https://github.com/vegito-app/ai-nestor/commit/a736e79119747a447918e1a1689f170b76b313a2))
* **docker:** remplacer les références de 'nestor-docker-login' par 'vegito-docker-login' dans le fichier devcontainer.mk ([cce8aa3](https://github.com/vegito-app/ai-nestor/commit/cce8aa32dff6c45a9b1c747ee2ab0018551c01c7))


### Bug Fixes

* **compose:** ajouter un symbole @ pour exécuter la commande de configuration du conteneur ([bb7e77f](https://github.com/vegito-app/ai-nestor/commit/bb7e77fc58013de770b429b2ec48d647fc12f204))
* **container-agent:** améliorer la gestion du démarrage de Hermes WebUI avec des délais d'attente et des vérifications d'état ([944e150](https://github.com/vegito-app/ai-nestor/commit/944e15069f7d3a9aeeea8690e34d6172f48bdd50))
* **container-agent:** vérifier l'installation de Desktop-X avant de le démarrer ([3ac5ba5](https://github.com/vegito-app/ai-nestor/commit/3ac5ba5e171faf4b7867b0ada6ac8de28e1cda1b))
* **container-install:** améliorer la persistance du cache pip et la gestion des erreurs lors de l'installation de Hermes WebUI ([196ac63](https://github.com/vegito-app/ai-nestor/commit/196ac635c97adab8c0e2ac225cc818755367a161))
* **docker:** corriger la version de l'image Nestor dans docker-compose.yml ([3fd2ff9](https://github.com/vegito-app/ai-nestor/commit/3fd2ff99d1f11d3385d64d0786b6a5ba1df892ca))
* **docker:** mettre à jour la version des images publiques Docker à v0.0.57 ([6ba351e](https://github.com/vegito-app/ai-nestor/commit/6ba351ef597321edb1a35971bc6a8af342264b15))
* **docker:** mettre à jour le contexte Debian pour l'image Docker Nestor ([9f1c937](https://github.com/vegito-app/ai-nestor/commit/9f1c9374f58090336cf26f4fdfccdb11039e6b72))

### [0.0.2](https://github.com/vegito-app/ai-nestor/compare/v0.0.1...v0.0.2) (2026-12-15)


### Features

* **docker:** ajuster les variables de configuration pour le dépôt et les images Docker ([8ebf09d](https://github.com/vegito-app/ai-nestor/commit/8ebf09d3070e93cc69b3701c982ef6adaa12cb67))
* **docker:** ajuster les variables de configuration pour le dépôt et les images Docker ([394f2e1](https://github.com/vegito-app/ai-nestor/commit/394f2e190d64ea607597630896fd0c7060137919))
* **docker:** mettre à jour la configuration des images Docker et ajuster les chemins des volumes ([da0686b](https://github.com/vegito-app/ai-nestor/commit/da0686bdff6accc1113bcf25a928935080c3acea))


### Bug Fixes

* **docker:** mettre à jour la version de l'image Docker à v0.0.55 ([655eb9f](https://github.com/vegito-app/ai-nestor/commit/655eb9fdf3f39a09d473ca2dbb8344aec569cbcb))

### [0.0.1](https://github.com/vegito-app/ai-nestor/compare/v0.0.0...v0.0.1) (2026-12-14)


### Features

* **agent,task:** add logging to OllamaClient and support tool names in Loop ([8a24686](https://github.com/vegito-app/ai-nestor/commit/8a24686d2dbfc6506bb7f6e29b348c2b01011ecf))
* **agent:** enhance environment awareness and logging ([f4d636b](https://github.com/vegito-app/ai-nestor/commit/f4d636b5273bfe50d6130aa20591fda3b0529485))
* **agent:** implement autonomous agent with API endpoints ([a6cb5d9](https://github.com/vegito-app/ai-nestor/commit/a6cb5d9e77cf048b00b1ad1cb7e5ddb8eb93dea2))
* **agents:** ajouter le fichier AGENTS.md pour décrire l'architecture et la philosophie de Nestor ([89072ef](https://github.com/vegito-app/ai-nestor/commit/89072efb1b87819b55bce9ac8756241df7aca7e3))
* **container-setup:** integrate new environment and configuration enhancements ([b53cfc7](https://github.com/vegito-app/ai-nestor/commit/b53cfc732daca7abc1c29a0c351efaf4c89bf595))
* **devcontainer:** enhance Docker devcontainer management ([7493256](https://github.com/vegito-app/ai-nestor/commit/74932567427d2af382f87ad7ee93731ade8cb150))
* **devtools:** enhance container setup and runtime behaviors ([e3a3d57](https://github.com/vegito-app/ai-nestor/commit/e3a3d579890930d603a1a9c171cad3fe6d6efcb6))
* **docker.mk:** ajouter des cibles pour la gestion de buildx et le nettoyage des caches ([c232579](https://github.com/vegito-app/ai-nestor/commit/c232579017e74a8509640664ca10fc49109a0a05))
* **docker:** add Dockerfile and scripts for Nestor environment setup ([06704d1](https://github.com/vegito-app/ai-nestor/commit/06704d120d39124aea5c2a853872a5a1b9a8d0fa))
* **docker:** add healthcheck and update Docker command setup ([e565448](https://github.com/vegito-app/ai-nestor/commit/e56544823c2332c7d64de73c876ad968079324a1))
* **docker:** ajouter des cibles de connexion pour les registres Docker de Vegito ([6d42d3b](https://github.com/vegito-app/ai-nestor/commit/6d42d3b4a737c20f19bd1c3c1bd26fc0d118fa7a))
* **docker:** ajouter la configuration de BuildKit pour ARM64 et les cibles de gestion de Buildx ([a3b642c](https://github.com/vegito-app/ai-nestor/commit/a3b642ce4e81d6fcd07e6db1443da29e3de2fd29))
* **docker:** renommer les cibles et ajuster la configuration pour le projet Vegito ([8ac0f2c](https://github.com/vegito-app/ai-nestor/commit/8ac0f2cf8f5b761d8c444e89841e06c08c032767))
* **hermes-webui:** update installation and configuration process ([e2be1ce](https://github.com/vegito-app/ai-nestor/commit/e2be1ce595f36dd8f2489a0b318667840e592465))
* **nestor:** add Docker Compose commands for managing containers ([c2c79c0](https://github.com/vegito-app/ai-nestor/commit/c2c79c069dce203db7f48a50d4dcc39ce6569360))
* **nestor:** add initial setup for Nestor container management ([c9357c2](https://github.com/vegito-app/ai-nestor/commit/c9357c2d9bc1a601c2855bf29dfd6ad13707009a))
* **nestor:** enhance AI container startup and configuration ([6f4d21a](https://github.com/vegito-app/ai-nestor/commit/6f4d21a74456141cc67d8135892c7bf67a7e60a0))
* **nestor:** update docker image references and add capabilities detection ([b6c9c20](https://github.com/vegito-app/ai-nestor/commit/b6c9c2059fabec4cdef116b9abcd428850613f70))
* **ollama:** add new model configuration and DNS settings ([3f819b8](https://github.com/vegito-app/ai-nestor/commit/3f819b8cddd35fc112a9157031ced1e229f3a089))
* **server:** add HTTP server with graceful shutdown and API endpoints ([0e0d04d](https://github.com/vegito-app/ai-nestor/commit/0e0d04d8b44e444dc617399d9ccf57049a7af844))
* **task:** enhance task management with concurrency control and improved state tracking ([f0a8188](https://github.com/vegito-app/ai-nestor/commit/f0a818889ea4d0e00917275e38972ddefb0a1f33))
* **task:** implement task completion tracking and enhance task handling ([0016b5b](https://github.com/vegito-app/ai-nestor/commit/0016b5bdddd1b6e7a28a8a1b9e1f1d1d6ad4dfd0))
* **tool-system:** integrate multiple command tools and refactor tool management ([9a8bac6](https://github.com/vegito-app/ai-nestor/commit/9a8bac6f3cd8887aa02376b01437c00ae404cb63))
* **vscode:** ajouter un fichier de configuration de lancement pour Go ([4c9bae7](https://github.com/vegito-app/ai-nestor/commit/4c9bae73fdbf2a9da02edd0c7ec45639373847fa))
* **workflow:** ajouter le fichier de workflow pour la publication de Vegito avec gestion des versions et des métadonnées ([2a23c5c](https://github.com/vegito-app/ai-nestor/commit/2a23c5c95d1521ea5b21dd3a84df6d6dc76fa9cb))


### Bug Fixes

* **docker-bake:** supprimer la référence au cache d'image Debian dans la cible vegito-nestor-version-ci ([7804ab7](https://github.com/vegito-app/ai-nestor/commit/7804ab74b12676729a12445a025754e816314ce0))
* **docker-compose:** update proxy installation and target port configurations ([2e56651](https://github.com/vegito-app/ai-nestor/commit/2e56651c5714ae5a2deacca0bddb6490b0060faa))
* **docker.mk:** mettre à jour la version de VEGITO_DOCKER_VERSION à v0.0.43 ([185f886](https://github.com/vegito-app/ai-nestor/commit/185f88674d8b3bdf55b570c2cfb4804160426538))
* **docker.mk:** mettre à jour la version de VEGITO_DOCKER_VERSION à v0.0.44 ([9a565cc](https://github.com/vegito-app/ai-nestor/commit/9a565cc40ae1613e9cb3276890957101ce1a49e0))
* **docker.mk:** mettre à jour la version de VEGITO_DOCKER_VERSION à v0.0.45 ([fa1be35](https://github.com/vegito-app/ai-nestor/commit/fa1be35c2d4cbc12043eae00429d4150cf7a4fee))
* **docker:** corriger le nom d'utilisateur non root et mettre à jour l'image du service dev à v0.0.53 ([a493fc4](https://github.com/vegito-app/ai-nestor/commit/a493fc446776a949a760a94f69ad0eb7ddf3ae29))
* **docker:** mettre à jour la version de VEGITO_DOCKER_VERSION à v0.0.52 et corriger l'image du service dev ([4e186f3](https://github.com/vegito-app/ai-nestor/commit/4e186f30588a29829264c75762ee8d0e218ee7a0))
* **workflow:** mettre à jour les versions des workflows à v1.44.0 ([7a4f358](https://github.com/vegito-app/ai-nestor/commit/7a4f3588760cf3f796dbf8d5959a55851e5a0f9c))
* **workflows:** mettre à jour les versions des workflows à v1.42.6 ([5cc852e](https://github.com/vegito-app/ai-nestor/commit/5cc852e601f067d9c6715d9829e887e2de4414bb))
* **workflow:** supprimer les entrées inutiles pour le préfixe de bucket de release et simplifier la configuration de build ([7b16f41](https://github.com/vegito-app/ai-nestor/commit/7b16f416c81506f9916c70e8c911be0517b48b48))
