let
  thor = "age1TODO-replace-with-thor-public-key";
  ivaldi = "age1k8k45k50n0av8vcl97cfvmnhpd4awzk5ffhkwmsp2y89scrd9fpstqyhk0";
  druce = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPH75Me4yVpJkd6cB1LLGibTID5yHMLtPvCM9qgGtpM7 druce@thor";
  all = [
    thor
    ivaldi
  ];
in
{
  "desec.age".publicKeys = [
    ivaldi
    druce
  ];
  "authelia-users.age".publicKeys = [
    ivaldi
    druce
  ];
}
