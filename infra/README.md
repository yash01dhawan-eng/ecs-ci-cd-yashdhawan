# Practice stack — blue/green + private DNS, one command

Ye Terraform stack wahi setup dobara banata hai jo 17 Dec 2026 ko haath se
banaya tha: ALB, blue/green target groups, listener rules, dono ECS services,
aur `internal.local` private hosted zone. Console mein 30 minute ke clicks
ab ek command hai — isiliye cleanup ke baad kal setup aaram se wapas aayega.

## Kya reuse hota hai, kya banta hai

Reuse (delete nahi hota): default VPC aur uske 2 subnet, ECS cluster
`sample-cicd-cluster`, task definition revisions (blue `:1`, green `:3`),
task security group, ECR images, OIDC role.

Banta hai (aur `destroy` se mit-ta hai): ALB `sample-cicd-alb`, uska
security group, dono target groups, listener + 2 rules, blue/green ECS
services, private hosted zone aur `green.internal.local` record.

Dhyaan do: purani teesri service (`sample-cicd-app-17dec2026-service-...`)
is stack mein nahi hai — woh sirf pehla test tha, uski zaroorat nahi.

## Kal setup wapas laana

Pehle AWS credentials chahiye terminal mein. Sabse aasan: AWS CloudShell
khol lo, wahan credentials pehle se hote hain. Terraform wahan install
karna padega, ya apne laptop par AWS CLI configure karke chalao.
Credentials kabhi chat mein mat bhejna.

```bash
cd practice-stack
terraform init     # ek baar, provider download hoga
terraform plan     # dekho kya-kya banega, kuch banta nahi
terraform apply    # type yes; ALB + services banenge, kuch minute lagenge
```

Apply ke baad outputs mein ALB ka naya DNS naam aur teeno test commands
milenge. Note karo: naya ALB matlab naya DNS naam — purana wala nahi chalega.

## Tests

1. Public naam → blue, Version 1.
2. `X-Test: green` header → green, Version 2.
3. `Host: green.internal.local` header → green, Version 2.
4. Ghar ke browser mein `http://green.internal.local` → resolve nahi hona
   chahiye. Yahi private DNS ka saboot hai.

Canary dekhna ho toh `main.tf` mein listener ke weights 9/0 se 9/1 karke
dobara `terraform apply` karo — 90% blue, 10% green.

## Cleanup

```bash
terraform destroy
```

Ek command, sahi order mein sab delete: services, ALB, target groups,
security group, hosted zone. Yahi IaC ka asal fayda hai — banana aur
mitana dono ek command, aur kuch bhoolne ka chance nahi.

## Aage ka kaam (CD session)

- CD pipeline nayi task definition revision register karegi; uske baad
  `variables.tf` mein green revision badalna hoga, ya CD khud service
  update karegi aur Terraform sirf infrastructure sambhalega.
- SG chaining: task port 3000 sirf ALB security group se.
- Public IP off: uske liye VPC endpoints lagenge (ECR + CloudWatch Logs).
