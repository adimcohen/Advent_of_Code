create or alter function fn_AOC_2024_Day07_CalcSingle(@Nums varchar(100)
														, @Operators varchar(100)
														, @Val bigint
														, @OpCount int
														) returns table
return with nums as
			(select cast([key] as int) ID, cast([value] as bigint) Num
				from openjson(@Nums)
			)
			, rec as
			(select ID, Num
				from Nums
				where ID = 0
				union all
				select n.ID, case op
									when '+' then r.Num + n.Num
									when '*' then r.Num * n.Num
									when '|' then cast(cast(r.Num as varchar(100)) + cast(n.Num as varchar(100)) as bigint)
								end Num
				from rec r
					inner join nums n on n.ID = r.ID + 1
					cross apply (select substring(@Operators, n.ID, 1) op) s
				where r.Num <= @Val
			)
		select top 1 1 IsMatch
		from rec
		where Num = @Val
			and ID = @OpCount
GO
declare @Input varchar(max) =
'190: 10 19
3267: 81 40 27
83: 17 5
156: 15 6
7290: 6 8 6 15
161011: 16 10 13
192: 17 8 14
21037: 9 7 18 13
292: 11 6 16 20'

drop table if exists #Input
drop table if exists #Operators
drop table if exists #Part1
drop table if exists #Operators2
drop table if exists #Part2

select ordinal RowID, Val, Nums, len(Nums) - len(replace(Nums, ',', '')) OpCount
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1)
	cross apply (select charindex(':', [value], 1) ind) i
	cross apply(select cast(left([value], ind - 1) as bigint) Val, '[' + replace(substring([value], ind + 2, 1000), ' ', ',') + ']' Nums) i1

;with i as
	(select max(OpCount) MaxOpCount
		from #Input
	)
	, rec as
	(select 1 Step, cast(op as varchar(100)) op
		from (values('+')
					, ('*')
			) s(op)
		union all
		select Step + 1 Step, cast(r.op + s.op as varchar(100))
		from rec r
			cross join (values('+')
								, ('*')
						) s(op)
		where Step < (select MaxOpCount from i)
	)
select op
into #Operators
from rec
where Step = (select MaxOpCount from i)

select Nums, RowID, Val, op
into #Part1
from #Input
	cross apply (select top 1 op
					from (select distinct left(op, OpCount) op
								from #Operators
							) s
					where exists
						(select *
							from fn_AOC_2024_Day07_CalcSingle(Nums, op, Val, OpCount)
						)
				) c

select sum(Val) Answer1
from #Part1

;with i as
	(select max(OpCount) MaxOpCount
		from #Input
	)
	, rec as
	(select 1 Step, cast(op as varchar(100)) op
		from (values('+')
					, ('*')
					, ('|')
			) s(op)
		union all
		select Step + 1 Step, cast(r.op + s.op as varchar(100))
		from rec r
			cross join (values('+')
								, ('*')
								, ('|')
						) s(op)
		where Step < (select MaxOpCount from i)
	)
select op
into #Operators2
from rec
where op like '%|%'
	and Step = (select MaxOpCount from i)
	
select RowID, Val, op, Nums
into #Part2
from #Input i
	cross apply (select top 1 cast([value] as varchar(100)) LastNumber
					from openjson(Nums)
					order by cast([key] as int) desc
				) n
	cross apply (select top 1 op
					from (select op
								from (select distinct left(op, OpCount) op
										from #Operators2
										) o
							) s
					where exists
						(select *
							from fn_AOC_2024_Day07_CalcSingle(Nums, op, Val, OpCount)
						)
				) c
where RowID not in (select p.RowID
					from #Part1 p
					)
	
select (select sum(Val)
		from #Part1
		)
		+
		(select sum(Val)
		from #Part2
		) Answer2