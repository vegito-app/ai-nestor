# Documentation only. Represent external Bake contexts as untagged leaves
# so the Dockersphere renderer can draw shared base images.
def image: strings | select(startswith("docker-image://"));
def node: "image:" + ltrimstr("docker-image://");

([.target[].contexts[]? | image] | unique) as $images
| .target |= with_entries(
    .value.context = (.key | sub("-(version|latest)-ci$"; ""))
    | .value.contexts |= ((. // {}) | map_values(
        if (image // false) then "target:" + node else . end
      ))
  )
| reduce $images[] as $ref (.;
    .target[($ref | node)] = {context: ($ref | split("/") | last)}
  )
