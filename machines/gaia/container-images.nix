# Registry manifest digests are pinned per image. See docs/pins.md for provenance
# and the explicit update procedure. Changing a tag elsewhere cannot advance these.
{
  # a5f27f1, verified with the OpenAI Luna caption backend.
  keystone = "ghcr.io/seearms/keystone-aio@sha256:cc9b5a68aa9fe068a74c189f8bef509d4ed564dc4bb0c266d45aa9a04dbe3621";
  matterjs = "ghcr.io/matter-js/matterjs-server@sha256:5591f9f65926ca4b13b34cfd9c9888cb9d9ee9f147fe0b04c8e025cbeeee0eb7";
  otbr = "docker.io/openthread/otbr@sha256:0010a108f54d352e293ea352e58a10a0831dcf7595e5eb598f4162b6267f28d1";
  koreader = "docker.io/koreader/kosync@sha256:bb3f13615365703315a43b9059f65e71e876440f867e23a42bf27f2fa18264e1";
}
