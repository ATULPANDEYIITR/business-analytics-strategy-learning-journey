// Day 118: transparent AI portfolio screening with hard data/risk gates.
#include <algorithm>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct UseCase{std::string name,type;int impact,feasibility,data,risk;};
struct Result{std::string name,type,gate;double score;};
int main(){
 std::vector<UseCase> input{
  {"Predictive churn prevention","Predictive",5,4,4,2},{"Demand forecasting","Predictive",4,4,5,2},
  {"GenAI service assistant","Generative",4,5,3,4},{"Automated pricing","Predictive",5,3,2,5}};
 std::vector<Result> out;
 for(const auto&x:input){
  if(x.impact<1||x.impact>5||x.feasibility<1||x.feasibility>5||x.data<1||x.data>5||x.risk<1||x.risk>5)return 1;
  double score=.35*x.impact+.25*x.feasibility+.25*x.data-.15*x.risk;
  std::string gate=(x.data<3||x.risk>=4)?"PILOT ONLY / CONTROL GAPS":(score>=3.5?"PRIORITIZE CONTROLLED PILOT":"REASSESS VALUE CASE");
  out.push_back({x.name,x.type,gate,score});
 }
 std::sort(out.begin(),out.end(),[](const auto&a,const auto&b){return a.score>b.score;});
 std::cout<<std::fixed<<std::setprecision(2)<<"AI FOR BUSINESS STRATEGY | Use-case portfolio\n";
 for(const auto&x:out)std::cout<<x.name<<" ("<<x.type<<"): score="<<x.score<<" | "<<x.gate<<"\n";
}
