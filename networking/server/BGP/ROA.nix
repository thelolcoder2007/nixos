{
  stdenvNoCC,
  registry,
  dn42-registry-wizard,
  ...
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dn42-roa";
  version = "0.1.0";
  src = registry;
  buildInputs = [
    dn42-registry-wizard
  ];
  dontConfigure = true;
  buildPhase = ''
    		runHook preBuild

    		mkdir -p $out
    		dn42-registry-wizard ${finalAttrs.src} roa v4 > $out/roa4.conf
    		dn42-registry-wizard ${finalAttrs.src} roa v6 > $out/roa6.conf

    		runHook postBuild
    	'';
})
