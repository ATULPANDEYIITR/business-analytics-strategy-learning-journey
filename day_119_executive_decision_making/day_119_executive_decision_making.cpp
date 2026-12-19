// Day 119: weighted initiative score with readiness and funding gates.
#include <algorithm>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct Initiative{std::string name;int fit,impact,confidence,readiness,urgency;double budget;};
struct Result{std::string name,action;double score,budget;};
int main(){
 std::vector<Initiative> v{
 {"Regional distribution expansion",5,5,3,3,4,70},
 {"Procurement workflow automation",4,4,4,5,4,35},
 {"New product tier",4,5,3,2,3,55},
 {"Customer retention program",5,4,4,4,5,25}};
 std::vector<Result> out;
 for(const auto&x:v){
  if(x.fit<1||x.fit>5||x.impact<1||x.impact>5||x.confidence<1||x.confidence>5||
     x.readiness<1||x.readiness>5||x.urgency<1||x.urgency>5||x.budget<0)return 1;
  double s=.30*x.fit+.25*x.impact+.20*x.confidence+.15*x.readiness+.10*x.urgency;
  std::string a=(x.readiness<3||x.budget>50)?"GATED: resolve readiness or funding":
    (s>=4?"APPROVE FOR EXECUTION PLAN":(s>=3.5?"PILOT / VALIDATE":"DEFER / REWORK"));
  out.push_back({x.name,a,s,x.budget});
 }
 std::sort(out.begin(),out.end(),[](const auto&a,const auto&b){return a.score>b.score;});
 std::cout<<std::fixed<<std::setprecision(2)<<"EXECUTIVE DECISION-MAKING | Initiative portfolio\n";
 for(const auto&x:out)std::cout<<x.name<<": score="<<x.score<<" budget="<<x.budget<<" lakh | "<<x.action<<"\n";
}
